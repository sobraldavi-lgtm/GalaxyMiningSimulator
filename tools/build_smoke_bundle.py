#!/usr/bin/env python3
"""Gera build/smoke_bundle.luau para o teste de jogabilidade (tests/smoke).

Lê default.project.json como o Rojo: resolve projetos aninhados e pastas de
scripts, e escreve uma árvore Luau com nomes, classes, propriedades e o código
de cada script. O teste reconstrói essa árvore com objetos simulados do Roblox
e executa os scripts de verdade. Não acessa a rede nem publica nada.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VECTOR_KEYS = {"Size", "Position", "Orientation"}
ENUM_KEYS = {
    "Material": "Material",
    "Shape": "PartType",
    "Font": "Font",
    "Face": "NormalId",
    "SizingMode": "SurfaceGuiSizingMode",
    "TopSurface": "SurfaceType",
    "BottomSurface": "SurfaceType",
}


def lua_string(text):
    level = 1
    while "]" + "=" * level + "]" in text:
        level += 1
    eq = "=" * level
    return "[" + eq + "[\n" + text + "]" + eq + "]"


def lua_value(key, value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        if key in ENUM_KEYS:
            return '{"Enum", "%s", "%s"}' % (ENUM_KEYS[key], value)
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, list) and len(value) == 3 and all(isinstance(v, (int, float)) for v in value):
        kind = "V3" if key in VECTOR_KEYS else "C3"
        return '{"%s", %s, %s, %s}' % (kind, value[0], value[1], value[2])
    if isinstance(value, dict) and "UDim" in value:
        return '{"UDim", %s, %s}' % tuple(value["UDim"])
    return "nil"


def script_class(file_name):
    if file_name.endswith(".server.luau"):
        return "Script", file_name[: -len(".server.luau")]
    if file_name.endswith(".client.luau"):
        return "LocalScript", file_name[: -len(".client.luau")]
    if file_name.endswith(".luau"):
        return "ModuleScript", file_name[: -len(".luau")]
    return None, None


def from_path(name, path, base):
    full = os.path.normpath(os.path.join(base, path))
    if full.endswith(".project.json"):
        with open(full, encoding="utf-8") as handle:
            project = json.load(handle)
        return from_node(name, project["tree"], os.path.dirname(full))
    if os.path.isdir(full):
        children = []
        for entry in sorted(os.listdir(full)):
            child_path = os.path.join(full, entry)
            if os.path.isdir(child_path):
                children.append(from_path(entry, child_path, base))
            else:
                cls, child_name = script_class(entry)
                if cls:
                    children.append(script_node(child_name, cls, child_path))
        return {"name": name, "class": "Folder", "props": {}, "children": children}
    cls, _ = script_class(os.path.basename(full))
    return script_node(name, cls, full)


def script_node(name, cls, full):
    with open(full, encoding="utf-8") as handle:
        source = handle.read()
    rel = os.path.relpath(full, ROOT)
    return {"name": name, "class": cls, "props": {}, "children": [], "source": source, "path": rel}


def from_node(name, node, base):
    if "$path" in node:
        result = from_path(name, node["$path"], base)
    else:
        result = {"name": name, "class": node.get("$className", "Folder"), "props": {}, "children": []}
    if "$className" in node:
        result["class"] = node["$className"]
    result["props"].update(node.get("$properties", {}))
    for key, child in node.items():
        if not key.startswith("$") and isinstance(child, dict):
            result["children"].append(from_node(key, child, base))
    return result


def emit(node, out, depth):
    pad = "\t" * depth
    out.append(pad + "{")
    out.append(pad + "\tName = %s, ClassName = %s," % (json.dumps(node["name"], ensure_ascii=False), json.dumps(node["class"])))
    props = []
    for key, value in node["props"].items():
        encoded = lua_value(key, value)
        if encoded != "nil":
            props.append("[%s] = %s" % (json.dumps(key), encoded))
    out.append(pad + "\tProps = { " + ", ".join(props) + " },")
    if "source" in node:
        out.append(pad + "\tPath = %s," % json.dumps(node["path"]))
        out.append(pad + "\tSource = " + lua_string(node["source"]) + ",")
    out.append(pad + "\tChildren = {")
    for child in node["children"]:
        emit(child, out, depth + 2)
    out.append(pad + "\t},")
    out.append(pad + "},")


def main():
    with open(os.path.join(ROOT, "default.project.json"), encoding="utf-8") as handle:
        project = json.load(handle)
    tree = from_node("Game", project["tree"], ROOT)
    out = ["-- Gerado por tools/build_smoke_bundle.py. Não editar.", "return"]
    emit(tree, out, 0)
    out[-1] = out[-1].rstrip(",")
    target = os.path.join(ROOT, "build", "smoke_bundle.luau")
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, "w", encoding="utf-8") as handle:
        handle.write("\n".join(out) + "\n")
    print("Árvore gerada em", os.path.relpath(target, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
