#!/usr/bin/env python3
"""Puente de Elaren con el portal Wayland de atajos globales.

Lee órdenes JSON por stdin y publica eventos JSON por stdout. El compositor
guarda las combinaciones; Elaren conserva las acciones que esas teclas llaman.

En Hyprland no se usa el portal: las combinaciones se instalan con
`hyprctl keyword bind … exec …` (o, con hyprland.lua, que no acepta
`keyword`, con `hyprctl eval 'hl.bind(…)'`) y cada una llama a la shell por IPC
(`call shortcuts activate <id>`). El dispatcher `global` del portal depende
del app id que xdg-desktop-portal le asigne a Elaren, y si no coincide con
`elaren` la tecla queda registrada pero no hace nada.
"""

import json
import os
import re
import signal
import subprocess
import sys
import uuid

HYPRLAND = bool(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"))

# Solo el portal (Plasma) necesita PyGObject: en Hyprland puede no estar.
if not HYPRLAND:
    import gi

    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib  # noqa: E402

PORTAL = "org.freedesktop.portal.Desktop"
PATH = "/org/freedesktop/portal/desktop"
IFACE = "org.freedesktop.portal.GlobalShortcuts"
REGISTRY = "org.freedesktop.host.portal.Registry"
REQUEST = "org.freedesktop.portal.Request"
APP_ID = "elaren"
SHORTCUTS = []
# Parte del comando de los atajos de Elaren en Hyprland: así se reconocen al
# reemplazarlos sin tocar los de hyprland.conf.
HYPRLAND_MARKER = " call shortcuts activate "
# Con hyprland.lua, `hyprctl binds` no muestra el comando: se reconocen por la
# descripción (`elaren:<id>`).
HYPRLAND_DESCRIPTION = "elaren:"
MODIFIER_MASKS = {"SUPER": 64, "CTRL": 4, "ALT": 8, "SHIFT": 1}

bus = None if HYPRLAND else Gio.bus_get_sync(Gio.BusType.SESSION, None)
session = ""
bind_attempted = False
context = None if HYPRLAND else GLib.MainContext.default()


def emit(**data):
    print(json.dumps(data, ensure_ascii=False), flush=True)


def set_actions(actions):
    global SHORTCUTS
    if not isinstance(actions, list):
        raise ValueError("La lista de acciones de Elaren no es válida")

    normalized = []
    seen = set()
    for action in actions:
        if not isinstance(action, list) or len(action) != 3:
            raise ValueError("Una acción de atajo tiene datos incompletos")
        shortcut_id, description, trigger = action
        if not all(isinstance(value, str) for value in action) or not shortcut_id or not description:
            raise ValueError("Una acción de atajo tiene texto inválido")
        if shortcut_id in seen:
            raise ValueError(f"El identificador de atajo está repetido: {shortcut_id}")
        seen.add(shortcut_id)
        normalized.append((shortcut_id, description, trigger))
    if not normalized:
        raise ValueError("Elaren no envió acciones para registrar")
    SHORTCUTS = normalized


def trigger_parts(trigger):
    parts = [part.strip().upper() for part in trigger.split("+") if part.strip()]
    if not parts:
        raise ValueError("La combinación está vacía")
    modifiers = parts[:-1]
    key = parts[-1]
    # Impr Pant, Pausa y las F pueden ir solas; el resto necesita modificador.
    if not modifiers and not re.fullmatch(r"PRINT|PAUSE|F\d+", key):
        raise ValueError("La combinación necesita una tecla y al menos un modificador")
    if any(modifier not in {"SUPER", "CTRL", "ALT", "SHIFT"} for modifier in modifiers):
        raise ValueError("Modificador no compatible con Hyprland")
    if len(set(modifiers)) != len(modifiers):
        raise ValueError("La combinación repite un modificador")
    if not key.replace("_", "").isalnum():
        raise ValueError("Tecla no compatible con Hyprland")
    return modifiers, key


def hyprctl(*args):
    """Corre hyprctl y devuelve el error ("" si anduvo)."""
    result = subprocess.run(["hyprctl", *args], capture_output=True, text=True, timeout=5)
    # hyprctl puede salir con 0 y aun así contestar un error por texto.
    reply = (result.stdout + result.stderr).strip()
    if result.returncode == 0 and reply.lower() in ("", "ok"):
        return ""
    return reply or f"hyprctl terminó con código {result.returncode}"


def hyprland_uses_lua():
    # Las versiones sin Lua no conocen `status`: contestan texto, no JSON.
    result = subprocess.run(["hyprctl", "-j", "status"], capture_output=True, text=True, timeout=5)
    try:
        return json.loads(result.stdout).get("configProvider") == "lua"
    except (json.JSONDecodeError, AttributeError):
        return False


def lua_string(text):
    # Los escapes de JSON (\\, \", \n) valen en Lua; los \uXXXX no.
    return json.dumps(text, ensure_ascii=False)


def hyprland_unbind(lua, modifiers, key):
    if lua:
        return hyprctl("eval", f"hl.unbind({lua_string(' + '.join([*modifiers, key]))})")
    return hyprctl("keyword", "unbind", f"{' '.join(modifiers)}, {key}")


def hyprland_bind(lua, modifiers, key, command, shortcut_id):
    if lua:
        chord = lua_string(" + ".join([*modifiers, key]))
        description = lua_string(HYPRLAND_DESCRIPTION + shortcut_id)
        return hyprctl("eval", f"hl.bind({chord}, hl.dsp.exec_cmd({lua_string(command)}), "
                               f"{{ description = {description} }})")
    return hyprctl("keyword", "bind", f"{' '.join(modifiers)}, {key}, exec, {command}")


def apply_hyprland_bindings(bindings, command_prefix=""):
    if not isinstance(bindings, list):
        raise ValueError("La lista de atajos de Hyprland no es válida")
    if bindings and (not isinstance(command_prefix, str) or HYPRLAND_MARKER not in command_prefix + " "):
        raise ValueError("Falta el comando para llamar a Elaren desde Hyprland")

    desired = []
    used = set()
    errors = []
    known_ids = {shortcut_id for shortcut_id, _description, _trigger in SHORTCUTS}
    # Una combinación mal guardada se saltea y se avisa: no frena a las demás.
    for binding in bindings:
        try:
            if not isinstance(binding, list) or len(binding) != 2:
                raise ValueError("Un atajo de Hyprland tiene datos incompletos")
            shortcut_id, trigger = binding
            if not isinstance(shortcut_id, str) or not isinstance(trigger, str):
                raise ValueError("Un atajo de Hyprland tiene datos inválidos")
            if not shortcut_id.replace("-", "").isalnum():
                raise ValueError(f"Identificador de atajo inválido: {shortcut_id}")
            if known_ids and shortcut_id not in known_ids:
                raise ValueError(f"La acción de Elaren no está registrada: {shortcut_id}")
            try:
                modifiers, key = trigger_parts(trigger)
            except ValueError as error:
                raise ValueError(f"{trigger}: {error}") from None
            # Orden fijo: hl.unbind compara el texto de la combinación.
            modifiers = [name for name in MODIFIER_MASKS if name in modifiers]
            chord = (tuple(sorted(modifiers)), key)
            if chord in used:
                raise ValueError(f"La combinación {trigger} está asignada más de una vez")
        except ValueError as error:
            errors.append(f"No asigné un atajo: {error}.")
            continue
        used.add(chord)
        desired.append((shortcut_id, modifiers, key, chord))

    result = subprocess.run(
        ["hyprctl", "binds", "-j"], capture_output=True, text=True, timeout=5, check=True
    )
    try:
        current = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        plain = subprocess.run(
            ["hyprctl", "binds"], capture_output=True, text=True, timeout=5, check=True
        )
        current = []
        for line in plain.stdout.splitlines():
            fields = {}
            for field in line.split(", "):
                name, separator, value = field.partition(": ")
                if separator:
                    fields[name.strip()] = value.strip()
            if all(name in fields for name in ("modmask", "key", "dispatcher", "arg")):
                try:
                    fields["modmask"] = int(fields["modmask"])
                except ValueError:
                    continue
                current.append(fields)
        if plain.stdout.strip() and not current:
            raise RuntimeError("Hyprland devolvió una lista de atajos que no pude leer") from error
    if not isinstance(current, list):
        raise RuntimeError("Hyprland devolvió una lista de atajos inesperada")

    def same_chord(bind, modifiers, key):
        try:
            mask = int(bind.get("modmask", -1))
        except (TypeError, ValueError):
            return False
        expected_mask = sum(MODIFIER_MASKS[modifier] for modifier in modifiers)
        return mask == expected_mask and str(bind.get("key", "")).upper() == key

    # Los de esta versión (exec + IPC) y los de la anterior (global, elaren:…).
    def is_managed(bind):
        dispatcher = bind.get("dispatcher")
        arg = str(bind.get("arg", ""))
        if str(bind.get("description", "")).startswith(HYPRLAND_DESCRIPTION):
            return True
        return (dispatcher == "global" and arg.startswith("elaren:")) or (
            dispatcher == "exec" and HYPRLAND_MARKER in arg + " ")

    managed = [bind for bind in current if is_managed(bind)]
    lua = hyprland_uses_lua()

    # Retirar solo combinaciones que Hyprland identifica como atajos de Elaren.
    for bind in managed:
        modifiers = [name for name, mask in MODIFIER_MASKS.items() if int(bind.get("modmask", 0)) & mask]
        key = str(bind.get("key", "")).upper()
        if not key:
            continue
        external = [other for other in current if other not in managed and same_chord(other, modifiers, key)]
        if external:
            errors.append(f"No pude liberar { '+'.join([*modifiers, key]) }: ya lo usa otro atajo.")
            continue
        error = hyprland_unbind(lua, modifiers, key)
        if error:
            errors.append(f"Hyprland no pudo liberar { '+'.join([*modifiers, key]) }: {error}")

    for shortcut_id, modifiers, key, _chord in desired:
        conflict = next((bind for bind in current if same_chord(bind, modifiers, key)
                         and bind not in managed), None)
        if conflict:
            errors.append(f"No asigné { '+'.join([*modifiers, key]) }: ya lo usa otro atajo.")
            continue
        error = hyprland_bind(lua, modifiers, key, f"{command_prefix} {shortcut_id}", shortcut_id)
        if error:
            errors.append(f"Hyprland no aceptó { '+'.join([*modifiers, key]) }: {error}")

    return " ".join(errors) if errors else "Atajos de Hyprland actualizados."


def portal_call(method, signature, args):
    return bus.call_sync(
        PORTAL, PATH, IFACE, method,
        GLib.Variant(f"({signature})", args), None,
        Gio.DBusCallFlags.NONE, 5000, None,
    ).unpack()


def request_call(method, signature, args):
    # La respuesta puede llegar apenas termina la llamada D-Bus. Suscribirse
    # después de recibir el request_handle deja una ventana donde se pierde.
    responses = {}

    def received(_connection, _sender, path, _interface, _signal, params):
        code, values = params.unpack()
        responses[path] = {"code": code, "values": values}

    sub = bus.signal_subscribe(
        None, REQUEST, "Response", None, None,
        Gio.DBusSignalFlags.NONE, received,
    )
    try:
        (request_path,) = portal_call(method, signature, args)
        deadline = GLib.get_monotonic_time() + 120 * 1_000_000
        while request_path not in responses and GLib.get_monotonic_time() < deadline:
            context.iteration(True)
        if request_path not in responses:
            raise TimeoutError("El portal no respondió a tiempo")
        response = responses[request_path]
        if response["code"] != 0:
            raise RuntimeError("La configuración de atajos se canceló")
        return response["values"]
    finally:
        bus.signal_unsubscribe(sub)


def create_session():
    token = uuid.uuid4().hex
    values = request_call("CreateSession", "a{sv}", ({
        "handle_token": GLib.Variant("s", "elaren_" + token[:12]),
        "session_handle_token": GLib.Variant("s", "elaren_" + token[12:24]),
    },))
    return values["session_handle"]


def register_host_app():
    try:
        bus.call_sync(
            PORTAL, PATH, REGISTRY, "Register",
            GLib.Variant("(sa{sv})", (APP_ID, {})), None,
            Gio.DBusCallFlags.NONE, 5000, None,
        )
    except GLib.Error as error:
        # Portales anteriores a xdg-desktop-portal 1.20 no tienen Registry y
        # todavía pueden inferir la identidad desde la unidad de systemd.
        message = str(error)
        if "UnknownMethod" in message or "UnknownInterface" in message:
            return
        raise


def list_shortcuts():
    token = "list_" + uuid.uuid4().hex[:12]
    values = request_call("ListShortcuts", "oa{sv}", (session, {
        "handle_token": GLib.Variant("s", token),
    }))
    return values.get("shortcuts", [])


def bind_shortcuts():
    global bind_attempted
    bind_attempted = True
    definitions = []
    for shortcut_id, description, trigger in SHORTCUTS:
        properties = {"description": GLib.Variant("s", description)}
        if trigger:
            properties["preferred_trigger"] = GLib.Variant("s", trigger)
        definitions.append((shortcut_id, properties))
    token = "bind_" + uuid.uuid4().hex[:12]
    values = request_call("BindShortcuts", "oa(sa{sv})sa{sv}", (
        session, definitions, "", {"handle_token": GLib.Variant("s", token)},
    ))
    return values.get("shortcuts", [])


def restore_shortcuts():
    """Reactiva los atajos ya guardados y devuelve la lista.

    El portal recuerda las combinaciones, pero cada sesión nueva tiene que
    llamar a BindShortcuts: con solo listarlas figuran asignadas y la tecla no
    hace nada. Se piden únicamente las conocidas, así no aparece el diálogo.
    """
    saved = list_shortcuts()
    actions = [[shortcut_id, properties.get("description") or shortcut_id, ""]
               for shortcut_id, properties in saved]
    if not actions:
        return saved
    set_actions(actions)
    return bind_shortcuts()


def configure():
    version = bus.call_sync(
        PORTAL, PATH, "org.freedesktop.DBus.Properties", "Get",
        GLib.Variant("(ss)", (IFACE, "version")), None,
        Gio.DBusCallFlags.NONE, 3000, None,
    ).unpack()[0]
    if version < 2:
        # BindShortcuts existe en v1 y permite asignar las teclas iniciales.
        if not list_shortcuts():
            return bind_shortcuts()
        raise RuntimeError("El portal instalado no permite volver a editar atajos")
    portal_call("ConfigureShortcuts", "osa{sv}", (session, "", {}))
    emit(type="status", message="Se abrió el configurador de atajos")


def on_signal(_connection, _sender, _path, _interface, signal_name, params):
    session_path, shortcut_id, *_rest = params.unpack()
    if session_path == session and signal_name == "Activated":
        emit(type="activated", id=shortcut_id)


def on_shortcuts_changed(_connection, _sender, _path, _interface, _signal, params):
    session_path, shortcuts = params.unpack()
    if session_path == session:
        emit(type="changed", shortcuts=shortcuts)


def hyprland_main():
    """Hyprland: sin portal, solo instalar y retirar combinaciones."""
    # Al salir no se retiran: al recargar la shell, el ayudante viejo borraría
    # los que acaba de poner el nuevo. Sin la shell, la tecla no hace nada.
    emit(type="ready", shortcuts=[])
    for line in sys.stdin:
        try:
            command = json.loads(line)
            if command.get("cmd") == "apply-hyprland":
                message = apply_hyprland_bindings(command.get("bindings"), command.get("command", ""))
                emit(type="hyprland-status", message=message)
            elif command.get("cmd") == "quit":
                break
        except Exception as error:  # reportar al panel sin tumbar la shell
            emit(type="hyprland-status", message=f"No pude instalar los atajos: {error}")


def main():
    global session, bind_attempted
    register_host_app()
    session = create_session()
    bus.signal_subscribe(
        PORTAL, IFACE, "Activated", PATH, None,
        Gio.DBusSignalFlags.NONE, on_signal,
    )
    bus.signal_subscribe(
        PORTAL, IFACE, "ShortcutsChanged", PATH, None,
        Gio.DBusSignalFlags.NONE, on_shortcuts_changed,
    )
    emit(type="ready", shortcuts=restore_shortcuts())

    loop = GLib.MainLoop()
    signal.signal(signal.SIGTERM, lambda *_args: loop.quit())
    signal.signal(signal.SIGINT, lambda *_args: loop.quit())

    def read_command(_source, condition):
        global bind_attempted, session
        if condition & GLib.IO_HUP:
            loop.quit()
            return False
        try:
            line = sys.stdin.readline()
            if not line:
                loop.quit()
                return False
            command = json.loads(line)
            if command.get("cmd") == "apply-hyprland":
                emit(type="hyprland-status", message=apply_hyprland_bindings(command.get("bindings")))
            elif command.get("cmd") == "configure":
                set_actions(command.get("actions"))
                if command.get("registerOnly"):
                    registered = list_shortcuts()
                    registered_ids = {shortcut[0] for shortcut in registered}
                    expected_ids = {shortcut[0] for shortcut in SHORTCUTS}
                    if registered and expected_ids.issubset(registered_ids):
                        emit(type="ready", shortcuts=registered)
                    else:
                        if bind_attempted:
                            bus.call_sync(
                                PORTAL, session, "org.freedesktop.portal.Session", "Close",
                                None, None, Gio.DBusCallFlags.NONE, 1000, None,
                            )
                            session = create_session()
                            bind_attempted = False
                        emit(type="ready", shortcuts=bind_shortcuts())
                    return True
                registered = list_shortcuts()
                registered_ids = {shortcut[0] for shortcut in registered}
                expected_ids = {shortcut[0] for shortcut in SHORTCUTS}
                if not registered or not expected_ids.issubset(registered_ids):
                    if bind_attempted:
                        bus.call_sync(
                            PORTAL, session, "org.freedesktop.portal.Session", "Close",
                            None, None, Gio.DBusCallFlags.NONE, 1000, None,
                        )
                        session = create_session()
                        bind_attempted = False
                    emit(type="ready", shortcuts=bind_shortcuts())
                else:
                    configure()
            elif command.get("cmd") == "quit":
                loop.quit()
                return False
        except Exception as error:  # reportar al panel sin tumbar la shell
            emit(type="error", message=str(error))
        return True

    input_channel = GLib.IOChannel.unix_new(sys.stdin.fileno())
    GLib.io_add_watch(
        input_channel, GLib.PRIORITY_DEFAULT,
        GLib.IO_IN | GLib.IO_HUP, read_command,
    )
    try:
        loop.run()
    finally:
        bus.call_sync(
            PORTAL, session, "org.freedesktop.portal.Session", "Close",
            None, None, Gio.DBusCallFlags.NONE, 1000, None,
        )


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_args: sys.exit(0))
    try:
        hyprland_main() if HYPRLAND else main()
    except Exception as error:
        emit(type="error", message=str(error))
        sys.exit(1)
