#!/usr/bin/env python3
"""Baixa as dependências Lazarus do MNote2 para build em CI (Linux amd64/arm64).

Resolve, a partir de src/MNote2.lpi, todos os pacotes exigidos que não fazem
parte da instalação do Lazarus:

* pacotes ``openai_*``: repositório https://github.com/marcelomaurin/CHATGPT;
* demais pacotes: Online Package Manager (packages.lazarus-ide.org).

As dependências dos próprios pacotes (.lpk) são resolvidas recursivamente.
Ao final grava em ``<destino>/packages.txt`` os .lpk a registrar com
``lazbuild --add-package-link``, em ordem de dependência.

Uso: ci_fetch_deps.py <diretorio_lazarus> <destino>
"""
import io
import json
import os
import re
import subprocess
import sys
import urllib.request
import zipfile

OPM_URL = "https://packages.lazarus-ide.org/"
CHATGPT_REPO = "https://github.com/marcelomaurin/CHATGPT.git"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def required_packages(path):
    with open(path, encoding="utf-8", errors="ignore") as f:
        text = f.read()
    # .lpi usa <RequiredPackages>; .lpk usa <RequiredPkgs>.
    m = re.search(r"<(RequiredPackages|RequiredPkgs)\b.*?</\1>", text, re.S)
    if not m:
        return []
    return re.findall(r'<PackageName Value="([^"]+)"', m.group(0))


def index_lpks(base):
    found = {}
    for dirpath, _dirs, files in os.walk(base):
        for name in files:
            if name.lower().endswith(".lpk"):
                found.setdefault(name[:-4].lower(), os.path.join(dirpath, name))
    return found


def http_get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "mnote2-ci"})
    with urllib.request.urlopen(req, timeout=300) as r:
        return r.read()


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    lazdir, dest = sys.argv[1], os.path.abspath(sys.argv[2])
    os.makedirs(dest, exist_ok=True)

    builtin = index_lpks(lazdir)
    print(f"Pacotes da instalação Lazarus: {len(builtin)}")

    chatgpt_dir = os.path.join(dest, "CHATGPT")
    if not os.path.isdir(chatgpt_dir):
        # Commit fixado em scripts/chatgpt.ref (build reproduzível); sem o
        # arquivo, usa a ponta do branch padrão.
        ref_file = os.path.join(ROOT, "scripts", "chatgpt.ref")
        ref = open(ref_file).read().strip() if os.path.exists(ref_file) else ""
        env = dict(os.environ, GIT_LFS_SKIP_SMUDGE="1")
        if ref:
            print(f"CHATGPT fixado em {ref}")
            subprocess.check_call(["git", "init", "-q", chatgpt_dir])
            subprocess.check_call(["git", "-C", chatgpt_dir, "fetch", "-q", "--depth", "1", CHATGPT_REPO, ref], env=env)
            subprocess.check_call(["git", "-C", chatgpt_dir, "checkout", "-q", "FETCH_HEAD"], env=env)
        else:
            subprocess.check_call(["git", "clone", "--depth", "1", CHATGPT_REPO, chatgpt_dir], env=env)
    available = index_lpks(os.path.join(chatgpt_dir, "pacote", "packages"))

    opm = json.loads(http_get(OPM_URL + "packagelist.json").decode("utf-8"))
    opm_zip_by_lpk = {}
    for key, data in opm.items():
        if not key.startswith("PackageData"):
            continue
        files = opm.get("PackageFiles" + key[len("PackageData"):], [])
        for pf in files:
            opm_zip_by_lpk.setdefault(pf["Name"][:-4].lower(), data["RepositoryFileName"])

    downloaded = set()
    order, visiting, done = [], set(), set()
    missing = []

    def locate(name):
        key = name.lower()
        if key in available:
            return available[key]
        zipname = opm_zip_by_lpk.get(key)
        if zipname and zipname not in downloaded:
            print(f"OPM: baixando {zipname} (para {name})")
            data = http_get(OPM_URL + zipname)
            target = os.path.join(dest, "opm", zipname[:-4])
            zipfile.ZipFile(io.BytesIO(data)).extractall(target)
            downloaded.add(zipname)
            available.update({k: v for k, v in index_lpks(target).items() if k not in available})
        return available.get(key)

    def visit(name):
        key = name.lower()
        if key in done or key in builtin:
            return
        if key in visiting:
            return
        visiting.add(key)
        lpk = locate(name)
        if lpk is None:
            missing.append(name)
            visiting.discard(key)
            return
        for dep in required_packages(lpk):
            visit(dep)
        visiting.discard(key)
        done.add(key)
        order.append(lpk)

    for pkg in required_packages(os.path.join(ROOT, "src", "MNote2.lpi")):
        visit(pkg)

    with open(os.path.join(dest, "packages.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(order) + "\n")
    print("Pacotes a registrar:")
    for p in order:
        print("  " + p)
    if missing:
        print("::error::Pacotes não encontrados: " + ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
