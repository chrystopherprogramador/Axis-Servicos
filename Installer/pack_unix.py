"""Monta o .deb (Linux) e os pacotes .app (macOS) do Axis Print Agent.
Uso: python pack_unix.py <versao> <pub-linux-x64> <pub-osx-x64> <pub-osx-arm64> <assets> <saida>
Roda em qualquer SO (preserva permissões de execução dentro dos pacotes)."""
import gzip, io, os, struct, sys, tarfile, time, zipfile

versao, pub_linux, pub_osx_x64, pub_osx_arm, assets, saida = sys.argv[1:7]
os.makedirs(saida, exist_ok=True)
EXE = "axis-print-agent"


def ler(p):
    with open(p, "rb") as f:
        return f.read()


# ---------------- .deb ----------------
def tar_gz(entradas):
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz", format=tarfile.GNU_FORMAT) as t:
        for nome, dados, modo, tipo in entradas:
            ti = tarfile.TarInfo(nome)
            ti.mtime = int(time.time()); ti.uid = ti.gid = 0; ti.uname = ti.gname = "root"
            if tipo == "dir":
                ti.type = tarfile.DIRTYPE; ti.mode = 0o755; t.addfile(ti)
            elif tipo == "link":
                ti.type = tarfile.SYMTYPE; ti.linkname = dados; ti.mode = 0o777; t.addfile(ti)
            else:
                ti.size = len(dados); ti.mode = modo; t.addfile(ti, io.BytesIO(dados))
    return buf.getvalue()


def ar(membros):
    out = b"!<arch>\n"
    for nome, dados in membros:
        cab = f"{nome + '/':<16}{int(time.time()):<12}{0:<6}{0:<6}{'100644':<8}{len(dados):<10}`\n"
        out += cab.encode() + dados
        if len(dados) % 2: out += b"\n"
    return out


desktop = f"""[Desktop Entry]
Type=Application
Name=Axis Print Agent
Comment=Agente de impressão do Axis
Exec=/opt/axis-print-agent/{EXE}
Icon=axis-print-agent
Terminal=false
Categories=Utility;
"""
exe_bytes = ler(os.path.join(pub_linux, EXE))
data = tar_gz([
    ("./opt", None, 0, "dir"), ("./opt/axis-print-agent", None, 0, "dir"),
    (f"./opt/axis-print-agent/{EXE}", exe_bytes, 0o755, "file"),
    ("./usr", None, 0, "dir"), ("./usr/bin", None, 0, "dir"),
    (f"./usr/bin/{EXE}", f"/opt/axis-print-agent/{EXE}", 0, "link"),
    ("./usr/share", None, 0, "dir"), ("./usr/share/applications", None, 0, "dir"),
    ("./usr/share/applications/axis-print-agent.desktop", desktop.encode(), 0o644, "file"),
    ("./usr/share/icons", None, 0, "dir"), ("./usr/share/icons/hicolor", None, 0, "dir"),
    ("./usr/share/icons/hicolor/256x256", None, 0, "dir"), ("./usr/share/icons/hicolor/256x256/apps", None, 0, "dir"),
    ("./usr/share/icons/hicolor/256x256/apps/axis-print-agent.png", ler(os.path.join(assets, "axis-256.png")), 0o644, "file"),
    ("./etc", None, 0, "dir"), ("./etc/xdg", None, 0, "dir"), ("./etc/xdg/autostart", None, 0, "dir"),
    ("./etc/xdg/autostart/axis-print-agent.desktop", desktop.encode(), 0o644, "file"),
])
control = f"""Package: axis-print-agent
Version: {versao}
Section: utils
Priority: optional
Architecture: amd64
Maintainer: Axis ERP <suporte@axis.local>
Recommends: cups-client
Description: Agente de impressao do Axis
 Recebe trabalhos de impressao (cupons, NFC-e, etiquetas) do Axis e imprime
 nas impressoras locais. Inicia junto com a sessao do usuario.
"""
postinst = "#!/bin/sh\nchmod 755 /opt/axis-print-agent/axis-print-agent\nexit 0\n"
prerm = "#!/bin/sh\npkill -x axis-print-agent 2>/dev/null || true\nexit 0\n"
ctrl = tar_gz([
    ("./control", control.encode(), 0o644, "file"),
    ("./postinst", postinst.encode(), 0o755, "file"),
    ("./prerm", prerm.encode(), 0o755, "file"),
])
deb = ar([("debian-binary", b"2.0\n"), ("control.tar.gz", ctrl), ("data.tar.gz", data)])
with open(os.path.join(saida, f"axis-print-agent_{versao}_amd64.deb"), "wb") as f:
    f.write(deb)


# ---------------- macOS (.icns + .app + Instalar.command) ----------------
def icns():
    partes = b""
    for tipo, arq in ((b"ic08", "axis-256.png"), (b"ic09", "axis-512.png")):
        d = ler(os.path.join(assets, arq))
        partes += tipo + struct.pack(">I", len(d) + 8) + d
    return b"icns" + struct.pack(">I", len(partes) + 8) + partes


info = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Axis Print Agent</string>
<key>CFBundleDisplayName</key><string>Axis Print Agent</string>
<key>CFBundleIdentifier</key><string>com.axis.printagent</string>
<key>CFBundleVersion</key><string>{versao}</string>
<key>CFBundleShortVersionString</key><string>{versao}</string>
<key>CFBundleExecutable</key><string>{EXE}</string>
<key>CFBundleIconFile</key><string>axis</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>11.0</string>
</dict></plist>
"""
instalar = """#!/bin/bash
# Instala o Axis Print Agent em /Applications e inicia (ele passa a abrir junto com o macOS).
cd "$(dirname "$0")"
APP="Axis Print Agent.app"
pkill -x axis-print-agent 2>/dev/null
rm -rf "/Applications/$APP"
cp -R "$APP" /Applications/ || { echo "Falha ao copiar para /Applications"; exit 1; }
xattr -cr "/Applications/$APP"
chmod +x "/Applications/$APP/Contents/MacOS/axis-print-agent"
open "/Applications/$APP"
echo "Axis Print Agent instalado. Ele inicia automaticamente junto com o macOS."
"""


def zip_mac(pub, nome):
    destino = os.path.join(saida, nome)
    with zipfile.ZipFile(destino, "w", zipfile.ZIP_DEFLATED) as z:
        def add(arq, dados, modo):
            zi = zipfile.ZipInfo(arq, time.localtime()[:6])
            zi.external_attr = (0o100000 | modo) << 16
            zi.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(zi, dados)
        base = "Axis Print Agent.app/Contents"
        add(f"{base}/MacOS/{EXE}", ler(os.path.join(pub, EXE)), 0o755)
        add(f"{base}/Resources/axis.icns", icns(), 0o644)
        add(f"{base}/Info.plist", info.encode(), 0o644)
        add("Instalar.command", instalar.replace("\r\n", "\n").encode(), 0o755)


zip_mac(pub_osx_arm, f"AxisPrintAgent-macOS-AppleSilicon-{versao}.zip")
zip_mac(pub_osx_x64, f"AxisPrintAgent-macOS-Intel-{versao}.zip")
print("ok")
