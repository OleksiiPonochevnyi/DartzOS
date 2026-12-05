#!/bin/bash
# DartzOS: actualizar a la version 2.0 sin borrar tu cuenta ni tus archivos
set -uo pipefail
[ "$(id -u)" = 0 ] || { echo "Hay que ejecutarlo con sudo:  sudo dartz-actualizar"; exit 1; }
echo "🐶 Actualizando DartzOS a la version 2.0"
if ! grep -qw persistence /proc/cmdline || [ -z "$(blkid -L persistence 2>/dev/null)" ]; then
  echo "❌ Este USB no tiene memoria: lo que actualice se perderia al apagar."; exit 1
fi
ACTUAL=$(cat /etc/dartzos/version 2>/dev/null || echo 1.4)
echo "   Tienes la $ACTUAL. Tu cuenta, tus archivos y tus programas se quedan."
export DEBIAN_FRONTEND=noninteractive
echo "🐶 [1/4] Programas nuevos (puede tardar unos minutos)"
apt-get update || { echo "❌ Sin internet"; exit 1; }
apt-get install -y --no-upgrade live-boot live-config live-config-systemd user-setup sudo locales console-setup keyboard-configuration fdisk e2fsprogs xorg xfce4 xfce4-terminal xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin xfce4-power-manager xfce4-screenshooter xfce4-taskmanager xfce4-notifyd lightdm lightdm-gtk-greeter greybird-gtk-theme elementary-xfce-icon-theme mousepad ristretto thunar-archive-plugin file-roller fonts-dejavu fonts-inter fonts-noto-color-emoji network-manager network-manager-gnome firefox-esr firefox-esr-l10n-es-es curl wget ca-certificates pipewire pipewire-pulse wireplumber pavucontrol fastfetch htop nano git cmatrix sl cowsay figlet lolcat fortune-mod fortunes-es bastet ninvaders moon-buggy firmware-brcm80211 firmware-misc-nonfree firmware-linux-free intel-microcode mbpfan plymouth plymouth-themes sassc libglib2.0-dev-bin libxml2-utils cheese calamares calamares-settings-debian zenity libnotify-bin light-locker accountsservice xdotool maim xclip xdg-user-dirs xz-utils gnome-keyring libpam-gnome-keyring xinput python3-gi gir1.2-gtk-3.0 gir1.2-wnck-3.0 python3-gi-cairo brightnessctl playerctl bluez libspa-0.2-bluetooth python3-pip ffmpeg pipewire-audio blueman pciutils pulseaudio-utils systemd-timesyncd shim-signed grub-efi-amd64-signed zstd || echo "   (algun programa no se pudo instalar, sigo)"
echo "🐶 [2/4] Archivos de DartzOS"

mkdir -p "$(dirname "/etc/NetworkManager/conf.d/wifi-powersave.conf")"
cat > "/etc/NetworkManager/conf.d/wifi-powersave.conf" <<'DZ_FIN'
# DartzOS: no apagar la radio WiFi (evita cortes de Bluetooth)
[connection]
wifi.powersave = 2
DZ_FIN
mkdir -p "$(dirname "/etc/X11/xorg.conf.d/30-touchpad.conf")"
cat > "/etc/X11/xorg.conf.d/30-touchpad.conf" <<'DZ_FIN'
# Trackpad del MacBook: tocar para hacer clic y scroll como en macOS
Section "InputClass"
    Identifier "DartzOS trackpad"
    MatchIsTouchpad "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "NaturalScrolling" "true"
    Option "ClickMethod" "clickfinger"
    Option "DisableWhileTyping" "on"
    # Scroll mas lento y suave (cuanto mas alto, mas despacio; lo normal es 15). Se cambia con "dartz-scroll"
    Option "ScrollPixelDistance" "90"
    # Puntero: aceleracion segun lo rapido que muevas el dedo, como en el Mac,
    # pero un poco mas tranquilo
    Option "AccelProfile" "adaptive"
    Option "AccelSpeed" "-0.25"
EndSection
DZ_FIN
mkdir -p "$(dirname "/etc/dartzos/bashrc")"
cat > "/etc/dartzos/bashrc" <<'DZ_FIN'
# ===== DartzOS terminal =====

# Prompt: dartz@DartzOS:~$
PS1='\[\e[1;33m\]\u\[\e[0m\]@\[\e[1;34m\]DartzOS\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]\$ '

# Paste commands without weird characters (^[[200~)
bind "set enable-bracketed-paste off" 2>/dev/null

# Fun commands
alias forrest='curl ascii.live/forrest'
alias parrot='curl parrot.live'
alias weather='curl "wttr.in/?lang=en"'
alias matrix='cmatrix'
alias train='sl'
alias tetris='bastet'
alias invaders='ninvaders'
alias moon='moon-buggy'
alias woof='fortune -s | cowsay'
alias info='fastfetch'
alias commands='ayuda'
alias ls='ls --color=auto'
alias ll='ls -la --color=auto'

# Old Spanish names still work
alias loro='curl parrot.live'
alias tiempo='curl "wttr.in/?lang=en"'
alias tren='sl'
alias marcianos='ninvaders'
alias luna='moon-buggy'
alias guau='fortune -s | cowsay'

# Welcome when opening the terminal
if [ -z "$DARTZ_HOLA" ]; then
  export DARTZ_HOLA=1
  command -v fastfetch >/dev/null && fastfetch
  echo "Type  commands  to see DartzOS's cool commands 🐶"
fi
DZ_FIN
mkdir -p "$(dirname "/etc/lightdm/lightdm.conf.d/50-dartzos-pantalla.conf")"
cat > "/etc/lightdm/lightdm.conf.d/50-dartzos-pantalla.conf" <<'DZ_FIN'
[Seat:*]
display-setup-script=/usr/local/sbin/dartz-pantalla-login
DZ_FIN
mkdir -p "$(dirname "/etc/mbpfan.conf")"
cat > "/etc/mbpfan.conf" <<'DZ_FIN'
# Ventiladores del MacBook en DartzOS: suben poco a poco (60 grados minimo, desde 72 sube, 90 a tope)
[general]
min_fan1_speed = 1800
max_fan1_speed = 6200
low_temp = 60
high_temp = 72
max_temp = 90
polling_interval = 2
DZ_FIN
mkdir -p "$(dirname "/etc/modprobe.d/brcmfmac.conf")"
cat > "/etc/modprobe.d/brcmfmac.conf" <<'DZ_FIN'
# WiFi Broadcom BCM43602 del MacBook Pro 2015.
# Desactiva funciones que a veces impiden conectarse a redes WPA2.
options brcmfmac feature_disable=0x82000
DZ_FIN
mkdir -p "$(dirname "/etc/pipewire/pipewire.conf.d/99-dartz-bluetooth.conf")"
cat > "/etc/pipewire/pipewire.conf.d/99-dartz-bluetooth.conf" <<'DZ_FIN'
# DartzOS: colchon de audio grande para que el Bluetooth no se corte
# cuando la CPU se satura (MacBook 2015, procesador lento).
context.properties = {
    default.clock.quantum     = 4096
    default.clock.min-quantum = 1024
    default.clock.max-quantum = 8192
}
DZ_FIN
mkdir -p "$(dirname "/etc/systemd/logind.conf.d/dartzos.conf")"
cat > "/etc/systemd/logind.conf.d/dartzos.conf" <<'DZ_FIN'
# Al cerrar la tapa: dormir (no apagar ni reiniciar). Al abrir pide la contraseña.
[Login]
HandleLidSwitch=suspend
HandleLidSwitchExternalPower=suspend
HandleLidSwitchDocked=ignore
DZ_FIN
mkdir -p "$(dirname "/etc/systemd/system/dartz-memoria.service")"
cat > "/etc/systemd/system/dartz-memoria.service" <<'DZ_FIN'
[Unit]
Description=DartzOS: preparar la memoria del USB
After=local-fs.target systemd-udev-trigger.service
Before=display-manager.service
ConditionKernelCommandLine=persistence

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/dartz-memoria-auto
TimeoutSec=600

[Install]
WantedBy=multi-user.target
DZ_FIN
mkdir -p "$(dirname "/etc/systemd/system/dartz-migrar.service")"
cat > "/etc/systemd/system/dartz-migrar.service" <<'DZ_FIN'
[Unit]
Description=DartzOS: aspecto nuevo para los usuarios tras actualizar
After=local-fs.target
Before=display-manager.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/dartz-migrar

[Install]
WantedBy=multi-user.target
DZ_FIN
mkdir -p "$(dirname "/etc/systemd/system/dartz-teclado.service")"
cat > "/etc/systemd/system/dartz-teclado.service" <<'DZ_FIN'
[Unit]
Description=DartzOS: teclado espanol tambien en la pantalla negra (consola)
After=console-setup.service keyboard-setup.service live-config.service

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'setupcon -k --force || true'

[Install]
WantedBy=multi-user.target
DZ_FIN
mkdir -p "$(dirname "/etc/systemd/system/lightdm.service.d/dartzos.conf")"
cat > "/etc/systemd/system/lightdm.service.d/dartzos.conf" <<'DZ_FIN'
# Cambia a la pantalla del escritorio en cuanto arranca (antes se quedaba en negro)
[Service]
ExecStartPost=-/bin/sh -c 'sleep 1; chvt 7'
DZ_FIN
mkdir -p "$(dirname "/etc/udev/rules.d/50-dartz-bluetooth-no-autosuspend.rules")"
cat > "/etc/udev/rules.d/50-dartz-bluetooth-no-autosuspend.rules" <<'DZ_FIN'
# DartzOS: el controlador Bluetooth USB no se suspende (evita microcortes de audio)
ACTION=="add", SUBSYSTEM=="usb", ENV{ID_USB_INTERFACES}=="*:e00101:*", TEST=="power/control", ATTR{power/control}="on"
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-ajuste.desktop")"
cat > "/etc/xdg/autostart/dartz-ajuste.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS: marca al colocar ventanas
Exec=dartz-ajuste
OnlyShowIn=XFCE;
NoDisplay=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-bienvenida.desktop")"
cat > "/etc/xdg/autostart/dartz-bienvenida.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS Welcome
Exec=/usr/local/bin/dartz-bienvenida
OnlyShowIn=XFCE;
NoDisplay=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-bluetooth.desktop")"
cat > "/etc/xdg/autostart/dartz-bluetooth.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS Bluetooth state
Exec=sh -c "sleep 4; dartz-bluetooth aplicar"
OnlyShowIn=XFCE;
NoDisplay=true
X-XFCE-Autostart-Override=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-escala.desktop")"
cat > "/etc/xdg/autostart/dartz-escala.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Tamaño de pantalla de DartzOS
Exec=/usr/local/bin/dartz-escala
OnlyShowIn=XFCE;
NoDisplay=true
X-XFCE-Autostart-Override=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-fondo-diario.desktop")"
cat > "/etc/xdg/autostart/dartz-fondo-diario.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS daily wallpaper
Exec=sh -c "sleep 6; dartz-fondo-diario aplicar"
OnlyShowIn=XFCE;
NoDisplay=true
X-XFCE-Autostart-Override=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-fondo.desktop")"
cat > "/etc/xdg/autostart/dartz-fondo.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Fondo de DartzOS
Exec=/usr/local/bin/dartz-fondo
OnlyShowIn=XFCE;
NoDisplay=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-noche.desktop")"
cat > "/etc/xdg/autostart/dartz-noche.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Luz nocturna de DartzOS
Exec=sh -c "sleep 3; /usr/local/bin/dartz-noche aplicar"
OnlyShowIn=XFCE;
NoDisplay=true
X-XFCE-Autostart-Override=true
DZ_FIN
mkdir -p "$(dirname "/etc/xdg/autostart/dartz-rendimiento-reset.desktop")"
cat > "/etc/xdg/autostart/dartz-rendimiento-reset.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS back to power-saving
Exec=sh -c "sleep 2; dartz-rendimiento reset"
OnlyShowIn=XFCE;
NoDisplay=true
X-XFCE-Autostart-Override=true
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/ayuda")"
cat > "/usr/local/bin/ayuda" <<'DZ_FIN'
#!/bin/bash
# List of DartzOS cool commands
if command -v figlet >/dev/null && command -v lolcat >/dev/null; then
  figlet -f standard DartzOS | lolcat
else
  echo "=== DartzOS ==="
fi
cat <<'EOF'

  🐶  COOL COMMANDS
  ─────────────────────────────────────────────
  forrest        Forrest Gump running in ASCII (Ctrl+C to quit)
  parrot         A dancing parrot (parrot.live)
  weather        The weather where you are
  matrix         Letters raining like in The Matrix
  train          A train rolls across the terminal
  woof           The dog says something
  info           Computer info with the logo

  🎮  GAMES
  ─────────────────────────────────────────────
  tetris         Tetris (bastet)
  invaders       Space Invaders
  moon           Lunar buggy jumping craters

  ☕  LIKE ON THE MAC
  ─────────────────────────────────────────────
  caffeinate     Stay awake until Ctrl+C (also: caffeinate -t 600)
  ⌘ + space      Search apps (like Spotlight)
  ⌘ + ⇧ + 3 / 4 / 5  Screenshot: screen / area / window (to the Desktop)
  + ctrl         Copy the screenshot instead of saving it
  ⌘ + C / V / X  Copy / paste / cut (also ⌘A ⌘Z ⌘F ⌘S ⌘W)
  ctrl+⌥+arrows  Window to the left/right/top/bottom
  ctrl+⌥+U I J K Window to a corner   ctrl+⌥+Enter maximize
  ctrl + ⌘ + F   Fullscreen (hides the top bar and the dock)
  ⌘ + Q          Close window       ⌘ + T  Terminal
  Close the lid  Sleeps, and asks for your password when you open it
  Ctrl + space   Switch keyboard (ES Mac / ES / US), top right
  ⇧ + 3          Middle dot ·     ⌥ + 1  |     ⌥ + º  \

  🛠  USEFUL
  ─────────────────────────────────────────────
  dartz-scroll   Change the trackpad scroll speed
  htop           See which programs use the computer (q to quit)
  sudo dartz-actualizar   Update to the latest DartzOS without erasing anything
  sudo dartz-copia guardar  Back up your account, files, apps and WiFi
  nano file      Edit a text file
  curl URL       Download or view a website from the terminal

  💾 Everything you do is saved only on the USB, even if you use it on another computer.

  Tip: Ctrl+C stops anything. Type 'clear' to clear the screen.
EOF
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/caffeinate")"
cat > "/usr/local/bin/caffeinate" <<'DZ_FIN'
#!/bin/bash
# caffeinate (like on macOS): keeps the computer from sleeping.
#   caffeinate            -> awake until you press Ctrl+C
#   caffeinate -t 600     -> awake for 600 seconds
#   caffeinate command    -> awake while the command runs
W="idle:sleep:handle-lid-switch"
if [ "$1" = "-t" ] && [ -n "$2" ]; then
  echo "☕ Awake for $2 seconds (Ctrl+C to stop)"
  exec systemd-inhibit --what=$W --who=caffeinate --why="caffeinate -t $2" sleep "$2"
elif [ $# -gt 0 ]; then
  exec systemd-inhibit --what=$W --who=caffeinate --why="$*" "$@"
else
  echo "☕ DartzOS won't sleep (not even when you close the lid) until you press Ctrl+C"
  exec systemd-inhibit --what=$W --who=caffeinate --why="caffeinate" sleep infinity
fi
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-acerca")"
cat > "/usr/local/bin/dartz-acerca" <<'DZ_FIN'
#!/usr/bin/python3
# "About This Mac" for DartzOS
import os, re, subprocess, math
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GdkPixbuf, GLib

def sh(*c):
    try: return subprocess.run(c, capture_output=True, text=True, timeout=3).stdout.strip()
    except Exception: return ""
def leer(f):
    try: return open(f).read().strip()
    except Exception: return ""

MODELOS = {
    "MacBookPro11,1": ("MacBook Pro", "Retina, 13-inch, Late 2013"),
    "MacBookPro12,1": ("MacBook Pro", "Retina, 13-inch, Early 2015"),
    "MacBookPro11,4": ("MacBook Pro", "Retina, 15-inch, Mid 2015"),
    "MacBookPro13,1": ("MacBook Pro", "13-inch, 2016"),
    "MacBookAir7,2":  ("MacBook Air", "13-inch, Early 2015"),
    "MacBookAir7,1":  ("MacBook Air", "11-inch, Early 2015"),
}
prod = leer("/sys/class/dmi/id/product_name")
marca = leer("/sys/class/dmi/id/sys_vendor")
es_mac = prod.startswith("MacBook")
nombre, sub = MODELOS.get(prod, (prod or "Computer", marca))
if es_mac and prod not in MODELOS:
    nombre, sub = re.sub(r"\d.*", "", prod).replace("MacBookPro", "MacBook Pro").replace("MacBookAir", "MacBook Air"), prod

cpu = ""; nucleos = ""
for l in leer("/proc/cpuinfo").splitlines():
    if l.startswith("model name") and not cpu: cpu = l.split(":", 1)[1].strip()
    if l.startswith("cpu cores") and not nucleos: nucleos = l.split(":", 1)[1].strip()
ghz = re.search(r"@ *([\d.]+)GHz", cpu)
cpu_c = re.sub(r"\((R|TM)\)|CPU|@.*", "", cpu).replace("  ", " ").strip()
cpu_txt = (f"{ghz.group(1)} GHz " if ghz else "") + (f"{cpu_c}, {nucleos} cores" if nucleos else cpu_c)

gpu = ""
for l in sh("lspci").splitlines():
    if "VGA" in l or "3D controller" in l or "Display controller" in l:
        gpu = l.split(":", 2)[-1].strip()
        gpu = re.sub(r"\(rev.*\)|Corporation|Integrated Graphics Controller", "", gpu)
        gpu = re.sub(r"\s+", " ", gpu).strip(); break
mem_kb = int((re.search(r"MemTotal:\s+(\d+)", leer("/proc/meminfo")) or [0, "0"])[1])
mem = f"{max(1, round(mem_kb / 1024 / 1024))} GB"

disco = "DartzOS USB drive"
for l in sh("lsblk", "-rpno", "NAME,TYPE,LABEL,SIZE,MODEL").splitlines():
    p = l.split()
    if len(p) >= 4 and p[1] == "disk" and p[2] == "DartzOS":
        disco = f"DartzOS USB drive ({p[3].replace('G', ' GB')})"; break

os_rel = dict(re.findall(r'^(\w+)="?([^"\n]*)"?', leer("/etc/os-release"), re.M))
sistema = os_rel.get("PRETTY_NAME", "DartzOS")

CSS = b"""
window, .fondo { background-color: #1e1e21; }
.nombre { font-family: Inter; font-weight: 700; font-size: 22pt; color: #f5f5f7; }
.sub { color: rgba(245,245,247,0.55); font-size: 10.5pt; }
.clave { color: #f5f5f7; font-weight: 600; font-size: 10.5pt; }
.valor { color: rgba(245,245,247,0.75); font-size: 10.5pt; }
.pie { color: rgba(245,245,247,0.4); font-size: 9pt; }
button.mas { background: rgba(255,255,255,0.14); color: #f5f5f7; border: none; border-radius: 7px;
             padding: 4px 16px; box-shadow: none; font-size: 10.5pt; }
button.mas:hover { background: rgba(255,255,255,0.22); }
"""
prov = Gtk.CssProvider(); prov.load_from_data(CSS)
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), prov, 800)

titulo = "About This Mac" if es_mac else "About This Computer"
w = Gtk.Window(title=titulo)
w.set_resizable(False); w.set_position(Gtk.WindowPosition.CENTER); w.connect("destroy", Gtk.main_quit)
caja = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6, margin=36)
caja.get_style_context().add_class("fondo"); w.add(caja)

img = "/usr/share/dartzos/portatil.svg"
if os.path.exists(img):
    try:
        caja.pack_start(Gtk.Image.new_from_pixbuf(GdkPixbuf.Pixbuf.new_from_file_at_size(img, 240, 170)), False, False, 10)
    except Exception: pass
for texto, clase, mb in ((nombre, "nombre", 0), (sub, "sub", 18)):
    l = Gtk.Label(label=texto); l.get_style_context().add_class(clase); l.set_margin_bottom(mb); caja.pack_start(l, False, False, 0)

g = Gtk.Grid(column_spacing=12, row_spacing=6, halign=Gtk.Align.CENTER); caja.pack_start(g, False, False, 0)
filas = [("Processor", cpu_txt), ("Graphics", gpu or "—"), ("Memory", mem), ("Startup Disk", disco), ("System", sistema)]
for i, (k, v) in enumerate(filas):
    a = Gtk.Label(label=k, xalign=1); a.get_style_context().add_class("clave")
    b = Gtk.Label(label=v, xalign=0); b.get_style_context().add_class("valor"); b.set_line_wrap(True); b.set_max_width_chars(34)
    b.set_selectable(True)
    g.attach(a, 0, i, 1, 1); g.attach(b, 1, i, 1, 1)

bt = Gtk.Button(label="More Info…", halign=Gtk.Align.CENTER, margin_top=22)
bt.get_style_context().add_class("mas")
bt.connect("clicked", lambda *_: subprocess.Popen(["xfce4-terminal", "--hold", "--title=System Information", "-x", "fastfetch"]))
caja.pack_start(bt, False, False, 0)
pie = Gtk.Label(label="DartzOS · made by Alex \U0001f436", margin_top=18); pie.get_style_context().add_class("pie")
caja.pack_start(pie, False, False, 0)
w.show_all()
Gtk.main()
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-ajuste")"
cat > "/usr/local/bin/dartz-ajuste" <<'DZ_FIN'
#!/usr/bin/python3
# Marca translucida al arrastrar una ventana a un borde (como en macOS):
# izquierda/derecha = media pantalla, arriba = pantalla entera. Al soltar, la ventana se coloca ahi.
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("Wnck", "3.0")
from gi.repository import Gtk, Gdk, GLib, Wnck
import cairo

BORDE = 3
class Marca(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_app_paintable(True)
        vis = self.get_screen().get_rgba_visual()
        if vis: self.set_visual(vis)
        self.connect("draw", self.dibujar)
        self.connect("realize", lambda w: w.input_shape_combine_region(cairo.Region()))  # los clics la atraviesan
        self.zona = None
    def dibujar(self, w, cr):
        cr.set_operator(cairo.OPERATOR_SOURCE); cr.set_source_rgba(0, 0, 0, 0); cr.paint()
        cr.set_operator(cairo.OPERATOR_OVER)
        a, h, r, m = self.get_allocated_width(), self.get_allocated_height(), 14, 6
        x0, y0, x1, y1 = m, m, a - m, h - m
        cr.new_path()
        cr.arc(x1 - r, y0 + r, r, -1.5708, 0); cr.arc(x1 - r, y1 - r, r, 0, 1.5708)
        cr.arc(x0 + r, y1 - r, r, 1.5708, 3.1416); cr.arc(x0 + r, y0 + r, r, 3.1416, 4.7124); cr.close_path()
        cr.set_source_rgba(1, 1, 1, 0.12); cr.fill_preserve()
        cr.set_source_rgba(1, 1, 1, 0.45); cr.set_line_width(1.5); cr.stroke()
    def poner(self, zona, rect):
        if zona == self.zona: return
        self.zona = zona
        if not zona: self.hide(); return
        self.move(rect.x, rect.y); self.resize(rect.width, rect.height); self.show_all(); self.queue_draw()

marca = Marca()
pantalla = Wnck.Screen.get_default(); pantalla.force_update()
estado = {"pulsado": False, "ventana": None, "pos": None, "arrastrando": False}

def mirar():
    d = Gdk.Display.get_default()
    seat = d.get_default_seat(); puntero = seat.get_pointer()
    _w, x, y, mascara = Gdk.get_default_root_window().get_device_position(puntero)
    pulsado = bool(mascara & Gdk.ModifierType.BUTTON1_MASK)
    if pulsado and not estado["pulsado"]:
        v = pantalla.get_active_window()
        estado.update(ventana=v, pos=v.get_geometry()[:2] if v else None, arrastrando=False)
    elif pulsado and estado["ventana"] and not estado["arrastrando"]:
        try:
            if estado["ventana"].get_geometry()[:2] != estado["pos"]: estado["arrastrando"] = True
        except Exception:
            estado["ventana"] = None
    estado["pulsado"] = pulsado
    zona = None
    if pulsado and estado["arrastrando"]:
        mon = d.get_monitor_at_point(x, y); g, wa = mon.get_geometry(), mon.get_workarea()
        if x <= g.x + BORDE:
            zona = ("izq", Gdk.Rectangle()); r = zona[1]; r.x, r.y, r.width, r.height = wa.x, wa.y, wa.width // 2, wa.height
        elif x >= g.x + g.width - 1 - BORDE:
            zona = ("der", Gdk.Rectangle()); r = zona[1]; r.x, r.y, r.width, r.height = wa.x + wa.width // 2, wa.y, wa.width - wa.width // 2, wa.height
        elif y <= g.y + BORDE:
            zona = ("arriba", Gdk.Rectangle()); r = zona[1]; r.x, r.y, r.width, r.height = wa.x, wa.y, wa.width, wa.height
    if zona: marca.poner(zona[0], zona[1])
    else: marca.poner(None, None)
    return True

GLib.timeout_add(50, mirar)
Gtk.main()
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-atajos")"
cat > "/usr/local/bin/dartz-atajos" <<'DZ_FIN'
#!/bin/bash
# DartzOS keyboard shortcuts — Windows style.
#   Switch windows: Alt+Tab   ·   Close: Alt+F4   ·   Copy/paste: Ctrl (native)
#   App menu: Super (⌘/Win) + Space   ·   Files: Super+E   ·   Lock: Ctrl+Super+L
# Safe to run anytime: it removes the old Mac (⌘) shortcuts and sets the new ones.
K="xfce4-keyboard-shortcuts"
set_(){ xfconf-query -c "$K" -p "$1" -n -t string -s "$2" 2>/dev/null || xfconf-query -c "$K" -p "$1" -s "$2" 2>/dev/null; }
del_(){ xfconf-query -c "$K" -p "$1" -r 2>/dev/null; }

# --- remove the old ⌘ (Super) remaps ---
for L in c v x a z f s w n; do del_ "/commands/custom/<Super>$L"; done
del_ "/xfwm4/custom/<Super>q"
del_ "/xfwm4/custom/<Super>m"
del_ "/xfwm4/custom/<Primary><Super>f"

# --- window switching: Alt+Tab (PCs) AND Super/⌘+Tab (works on the Mac too) ---
set_ "/xfwm4/custom/<Alt>Tab" "cycle_windows_key"
set_ "/xfwm4/custom/<Alt><Shift>Tab" "cycle_reverse_windows_key"
set_ "/xfwm4/custom/<Super>Tab" "cycle_windows_key"
set_ "/xfwm4/custom/<Super><Shift>Tab" "cycle_reverse_windows_key"
# --- close / show desktop ---
set_ "/xfwm4/custom/<Alt>F4" "close_window_key"
set_ "/xfwm4/custom/<Super>d" "show_desktop_key"

# --- app launcher and handy keys (Super = the ⌘ / Windows key) ---
set_ "/commands/custom/<Super>space" "xfce4-popup-whiskermenu"
set_ "/commands/custom/<Super>e" "thunar"
set_ "/commands/custom/<Super>t" "xfce4-terminal"
set_ "/commands/custom/<Primary><Super>l" "xflock4"

# --- screenshots ---
# PCs with a Print key (Windows style):
set_ "/commands/custom/Print" "dartz-captura completa"
set_ "/commands/custom/<Shift>Print" "dartz-captura zona"
set_ "/commands/custom/<Alt>Print" "dartz-captura ventana"
# Mac keyboards (no Print key): ⌘(Super)+Shift+3/4/5, like macOS.
# Bind the literal digit AND the shifted symbol so it works on ES and US layouts
# (on the Spanish layout Shift+3=· , Shift+4=$ , Shift+5=% ).
for s in "3:completa" "4:zona" "5:ventana"; do
  k="${s%%:*}"; m="${s##*:}"
  set_ "/commands/custom/<Super><Shift>$k" "dartz-captura $m"
  set_ "/commands/custom/<Primary><Super><Shift>$k" "dartz-captura $m copiar"
done
for s in "periodcentered:completa" "numbersign:completa" "dollar:zona" "percent:ventana"; do
  k="${s%%:*}"; m="${s##*:}"
  set_ "/commands/custom/<Super>$k" "dartz-captura $m"
  set_ "/commands/custom/<Primary><Super>$k" "dartz-captura $m copiar"
done
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-bienvenida")"
cat > "/usr/local/bin/dartz-bienvenida" <<'DZ_FIN'
#!/bin/bash
# DartzOS welcome assistant: creates your user (and optionally installs Google Chrome).
# Runs only on the USB's internal "dartz" user, and only until you create your user.
MARCA=/var/lib/dartzos/usuario-creado
[ -d /run/live ] || exit 0
[ "$(id -un)" = "dartz" ] || exit 0

sin_autologin() {
  sudo sed -i -E 's/^(autologin-user|autologin-user-timeout|autologin-session)=/#&/' /etc/lightdm/lightdm.conf 2>/dev/null
  sudo grep -rl '^autologin-user' /etc/lightdm/lightdm.conf.d 2>/dev/null | xargs -r sudo sed -i -E 's/^(autologin-user)/#\1/'
  printf '[Seat:*]\ngreeter-hide-users=false\nuser-session=xfce\n' | sudo tee /etc/lightdm/lightdm.conf.d/90-dartzos.conf >/dev/null
}
# If you already created your user but it still logs in as "dartz", go back to the password screen
if [ -f "$MARCA" ]; then sin_autologin; sudo systemctl restart lightdm; exit 0; fi
sleep 5
T="Welcome to DartzOS"
zenity --info --title="$T" --width=460 --ok-label="Start" \
  --text="<big><b>Hi! 🐶</b></big>\n\nLet's set up DartzOS for you:\n\n  1. Create your user and password\n  2. Install Google Chrome (if you have internet)\n\nEverything is saved on the USB." || exit 0

# Does it have a backup from another DartzOS? Then restore everything and we're done
COPIA=$(sudo /usr/local/sbin/dartz-copia buscar 2>/dev/null)
if [ -n "$COPIA" ]; then
  zenity --question --title="$T" --width=470 --ok-label="Yes, restore everything" --cancel-label="No, start fresh" \
    --text="<big><b>I found your backup! 🐶</b></big>\n\n<tt>$(basename "$COPIA")</tt>\n\nShall I restore your account, your files, your apps and your WiFi networks?" || COPIA=""
elif zenity --question --title="$T" --width=470 --ok-label="Yes, restore my backup" --cancel-label="No, start fresh" \
   --text="<b>Do you have a DartzOS backup?</b>\n\n(The one made with <tt>sudo dartz-copia guardar</tt>.)\nIt restores your account, your password, your files, your apps and your WiFi networks."; then
  zenity --info --width=460 --text="Choose the file <b>DartzOS-copia-….tar.zst</b>.\n\nIf it's on another disk (for example BOOTCAMP), open it in the list on the left.\nIf the backup is split, choose the one ending in <b>.parte-00</b>."
  COPIA=$(zenity --file-selection --title="Your DartzOS backup" --file-filter="DartzOS backups | DartzOS-copia-*") || COPIA=""
fi
if [ -n "$COPIA" ]; then
  if true; then
    sudo /usr/local/sbin/dartz-copia restaurar "$COPIA" | zenity --progress --title="Restoring your DartzOS" --width=460 --auto-close --no-cancel
    U2=$(ls -1 /home | grep -vx dartz | head -1)
    if [ -n "$U2" ] && id "$U2" >/dev/null 2>&1; then
      sin_autologin
      sudo mkdir -p /var/lib/AccountsService/users
      printf '[User]\nSystemAccount=true\n' | sudo tee /var/lib/AccountsService/users/dartz >/dev/null
      sudo mkdir -p /var/lib/dartzos && sudo touch "$MARCA"
      sudo passwd -l dartz >/dev/null 2>&1
      zenity --info --title="$T" --width=440 --ok-label="Log in" \
        --text="<big><b>Everything restored! 🎉</b></big>\n\nLog in with your user <b>$U2</b> and your usual password."
      sudo systemctl restart lightdm; exit 0
    fi
    zenity --error --width=420 --text="The backup couldn't be restored. Let's create a new user."
  fi
fi

while true; do
  DATOS=$(zenity --forms --title="Create your user" --width=460 --separator="|" \
    --text="You'll use this to log in to DartzOS every time you turn it on." \
    --add-entry="Your name" --add-entry="Username (lowercase, no spaces)" \
    --add-password="Password" --add-password="Repeat the password") || exit 0
  IFS='|' read -r NOMBRE USUARIO P1 P2 <<< "$DATOS"
  USUARIO=$(printf '%s' "$USUARIO" | tr 'A-Z' 'a-z')
  if ! [[ "$USUARIO" =~ ^[a-z][a-z0-9_-]{1,30}$ ]]; then
    zenity --error --width=400 --text="The username can only have lowercase letters, numbers, - and _, and must start with a letter."; continue; fi
  if [ "$USUARIO" = dartz ] || [ "$USUARIO" = root ] || id "$USUARIO" >/dev/null 2>&1; then
    zenity --error --width=400 --text="That username can't be used. Choose another one."; continue; fi
  if [ ${#P1} -lt 4 ]; then zenity --error --width=400 --text="The password must be at least 4 characters."; continue; fi
  if [ "$P1" != "$P2" ]; then zenity --error --width=400 --text="The passwords don't match."; continue; fi
  [ -z "$NOMBRE" ] && NOMBRE="$USUARIO"
  break
done

(
echo "10"; echo "# Creating your user..."
sudo useradd -m -s /bin/bash -c "$NOMBRE" "$USUARIO"
printf '%s:%s\n' "$USUARIO" "$P1" | sudo chpasswd
for g in sudo audio video plugdev netdev bluetooth lpadmin scanner users input; do
  getent group $g >/dev/null && sudo usermod -aG $g "$USUARIO"
done
# Make saved WiFi networks work for all users
sudo sed -i '/^permissions=/d' /etc/NetworkManager/system-connections/*.nmconnection 2>/dev/null
echo "60"; echo "# Turning on password login..."
sin_autologin
sudo mkdir -p /var/lib/AccountsService/users /var/lib/AccountsService/icons
printf '[User]\nSystemAccount=true\n' | sudo tee /var/lib/AccountsService/users/dartz >/dev/null
sudo cp /usr/share/dartzos/icono-128.png "/var/lib/AccountsService/icons/$USUARIO"
printf '[User]\nIcon=/var/lib/AccountsService/icons/%s\n' "$USUARIO" | sudo tee "/var/lib/AccountsService/users/$USUARIO" >/dev/null
echo "100"
) | zenity --progress --title="$T" --width=420 --auto-close --no-cancel

if zenity --question --title="Google Chrome" --width=440 --ok-label="Install Chrome" --cancel-label="Later" \
   --text="Do you want to install <b>Google Chrome</b> now?\n\nYou need internet: connect to WiFi (top right) before clicking Install.\n\nOtherwise, you can do it later from the menu → <i>Install Google Chrome</i>."; then
  sudo /usr/local/sbin/dartz-instalar-chrome "$USUARIO" | zenity --progress --pulsate --title="Installing Google Chrome" --width=420 --auto-close --no-cancel \
    --text="Downloading Chrome... (may take a few minutes)"
  if command -v google-chrome >/dev/null; then
    zenity --info --width=380 --text="✅ Google Chrome installed."
  else
    zenity --warning --width=420 --text="Chrome couldn't be installed (is there internet?).\nTry later from the menu → Install Google Chrome."
  fi
fi

sudo mkdir -p /var/lib/dartzos && sudo touch "$MARCA"
sudo passwd -l dartz >/dev/null 2>&1
zenity --info --title="$T" --width=440 --ok-label="Log in" \
  --text="<big><b>All set, $NOMBRE! 🎉</b></big>\n\nFrom now on DartzOS will ask for your password when you turn it on and when you open the lid.\n\nThis session will now close and you'll log in with your user."
sudo systemctl restart lightdm
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-bluetooth")"
cat > "/usr/local/bin/dartz-bluetooth" <<'DZ_FIN'
#!/bin/bash
# Remembers whether you left Bluetooth OFF, so it stays off after a reboot.
#   dartz-bluetooth aplicar   -> apply the saved state (runs automatically at login)
# If you never turned it off, this does nothing (Bluetooth works as usual).
M="$HOME/.config/dartzos-bluetooth"
command -v bluetoothctl >/dev/null 2>&1 || exit 0
case "${1:-aplicar}" in
  aplicar|apply)
    if [ "$(cat "$M" 2>/dev/null)" = off ]; then
      bluetoothctl power off >/dev/null 2>&1
    fi
    ;;
esac
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-cafe")"
cat > "/usr/local/bin/dartz-cafe" <<'DZ_FIN'
#!/bin/bash
# "Awake" switch: turns on/off keeping the computer from sleeping
PID="$XDG_RUNTIME_DIR/dartz-cafe.pid"
if [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; then
  kill "$(cat "$PID")"; rm -f "$PID"
  notify-send -i dartzos "Awake off" "DartzOS will sleep normally again."
else
  systemd-inhibit --what=idle:sleep:handle-lid-switch --who=DartzOS --why="Awake" sleep infinity &
  echo $! > "$PID"
  notify-send -i dartzos "☕ Awake on" "DartzOS won't sleep, not even when you close the lid. Press again to turn it off."
fi
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-captura")"
cat > "/usr/local/bin/dartz-captura" <<'DZ_FIN'
#!/bin/bash
# Screenshots like on the Mac, without opening any window:
#   ⌘⇧3 whole screen · ⌘⇧4 area · ⌘⇧5 window · with Ctrl too -> copied (not saved)
# Saved to the Desktop as "Screenshot 2026-11-16 at 22.46.12.png"
MODO="${1:-completa}"; COPIAR="${2:-}"
DIR=$(xdg-user-dir DESKTOP 2>/dev/null); [ -d "$DIR" ] && [ "$DIR" != "$HOME" ] || DIR="$HOME/Desktop"
mkdir -p "$DIR"
F="$DIR/Screenshot $(date +%Y-%m-%d) at $(date +%H.%M.%S).png"
case "$MODO" in
  zona)    OPC=(-s -u -b 2 -c 0.16,0.6,1,0.9 -d 0.3) ;;   # -d: wait for the blue frame to disappear
  ventana) OPC=(-i "$(xdotool getactivewindow)") ;;
  *)       OPC=() ;;
esac
TMP=$(mktemp --suffix=.png)
if ! maim "${OPC[@]}" "$TMP" 2>/dev/null; then rm -f "$TMP"; exit 0; fi   # Esc = cancel
if [ "$COPIAR" = copiar ]; then
  xclip -selection clipboard -t image/png -i "$TMP"; rm -f "$TMP"
  notify-send -i camera-photo -t 2000 "Screenshot copied" "Paste it with ⌘V"
else
  mv "$TMP" "$F"
  notify-send -i "$F" -t 3000 "Screenshot saved" "On the Desktop: $(basename "$F")"
fi
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-color")"
cat > "/usr/local/bin/dartz-color" <<'DZ_FIN'
#!/bin/bash
# DartzOS Accent Color: tints small UI details (selection, switches, sliders, progress bars).
#   dartz-color          -> pick a color
#   dartz-color remove   -> back to the default blue
CSS="$HOME/.config/gtk-3.0/gtk.css"
MS="DARTZ-ACCENT-START"
ME="DARTZ-ACCENT-END"
mkdir -p "$HOME/.config/gtk-3.0"; touch "$CSS"

quitar() {
  [ -f "$CSS" ] || return
  awk -v s="$MS" -v e="$ME" '
    index($0,s){skip=1}
    !skip{print}
    index($0,e){skip=0}
  ' "$CSS" > "$CSS.tmp" && mv "$CSS.tmp" "$CSS"
}

if [ "$1" = remove ] || [ "$1" = quitar ]; then
  quitar
  notify-send -i preferences-desktop-theme "Accent color" "Back to the default blue. Reopen your apps to see it." 2>/dev/null
  exit 0
fi

C=$(zenity --color-selection --title="Accent color" --show-palette 2>/dev/null) || exit 0
if [[ "$C" == rgb* ]]; then
  IFS='(),' read -r _ r g b _ <<< "$C"
  HEX=$(printf '#%02x%02x%02x' "$r" "$g" "$b")
else
  HEX="$C"
fi

quitar
cat >> "$CSS" <<EOF
/* $MS */
@define-color dartz_accent $HEX;
selection, *:selected, *:selected:focus { background-color: $HEX; }
check:checked, radio:checked { background-color: $HEX; border-color: $HEX; }
switch:checked { background-color: $HEX; }
progressbar progress, levelbar block.filled { background-color: $HEX; }
scale highlight { background-color: $HEX; }
entry:focus, textview text:focus { border-color: $HEX; }
/* $ME */
EOF
notify-send -i preferences-desktop-theme "Accent color" "Color applied. Reopen your apps to see it everywhere." 2>/dev/null
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-control")"
cat > "/usr/local/bin/dartz-control" <<'DZ_FIN'
#!/usr/bin/python3
# DartzOS Control Center (like macOS): wifi, bluetooth, do not disturb,
# brightness, volume and music. Opens/closes from the icon in the top bar.
import os, sys, signal, subprocess, shutil, threading
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GLib

PID = f"/tmp/dartz-control-{os.getuid()}.pid"
try:  # second click on the icon = close
    old = int(open(PID).read())
    os.kill(old, signal.SIGTERM)
    os.remove(PID)
    sys.exit(0)
except Exception:
    pass
open(PID, "w").write(str(os.getpid()))

def sh(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=2).stdout.strip()
    except Exception:
        return ""
def run(*cmd):
    try:
        subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

CSS = b"""
window { background: transparent; }
.panel { background-color: rgba(34,34,38,0.86); border-radius: 18px;
         border: 1px solid rgba(255,255,255,0.13); padding: 12px; }
.tile { background-color: rgba(255,255,255,0.08); border-radius: 14px; padding: 10px 12px; }
.tile label { color: #f5f5f7; }
.titulo { font-family: Inter; font-weight: 600; font-size: 10.5pt; }
.sub { color: rgba(245,245,247,0.6); font-size: 9pt; }
button.circulo { min-width: 30px; min-height: 30px; border-radius: 999px; padding: 0;
                 background: rgba(255,255,255,0.18); border: none; box-shadow: none; color: #fff; }
button.circulo.on { background: #0a84ff; }
button.plano { background: transparent; border: none; box-shadow: none; color: #f5f5f7; padding: 2px; }
button.cuadro { background: rgba(255,255,255,0.08); border: none; border-radius: 14px;
                box-shadow: none; color: #f5f5f7; padding: 8px; }
button.cuadro.on { background: #0a84ff; }
scale trough { min-height: 22px; border-radius: 11px; background: rgba(255,255,255,0.14); border: none; }
scale highlight { border-radius: 11px; background: #f5f5f7; border: none; }
scale slider { min-width: 22px; min-height: 22px; border-radius: 11px; background: #ffffff;
               border: none; box-shadow: 0 1px 3px rgba(0,0,0,0.4); margin: 0; }
"""

class Centro(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.set_decorated(False); self.set_skip_taskbar_hint(True); self.set_skip_pager_hint(True)
        self.set_keep_above(True); self.set_type_hint(Gdk.WindowTypeHint.DIALOG)
        self.set_app_paintable(True)
        vis = self.get_screen().get_rgba_visual()
        if vis: self.set_visual(vis)
        prov = Gtk.CssProvider(); prov.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), prov, 800)
        self.connect("focus-out-event", lambda *a: self.salir())
        self.connect("key-press-event", lambda w, e: e.keyval == Gdk.KEY_Escape and self.salir())

        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        panel.get_style_context().add_class("panel")
        self.add(panel)

        fila = Gtk.Box(spacing=10); panel.pack_start(fila, False, False, 0)
        # Network: wifi and bluetooth
        red = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        red.get_style_context().add_class("tile"); fila.pack_start(red, True, True, 0)
        self.b_wifi, self.l_wifi = self.interruptor(red, "network-wireless-symbolic", "Wi‑Fi", self.wifi_cambiar, self.wifi_reparar)
        self.b_bt, self.l_bt = self.interruptor(red, "bluetooth-active-symbolic", "Bluetooth", self.bt_cambiar)
        # Right: do not disturb + shortcuts
        der = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10); fila.pack_start(der, True, True, 0)
        self.b_dnd = self.cuadro("weather-clear-night-symbolic", "Do Not Disturb", self.dnd_cambiar)
        der.pack_start(self.b_dnd, True, True, 0)
        pequenos = Gtk.Box(spacing=10, homogeneous=True); der.pack_start(pequenos, True, True, 0)
        pequenos.pack_start(self.cuadro("camera-photo-symbolic", "Screenshot",
                            lambda b: (self.salir(), run("dartz-captura", "zona"))), True, True, 0)
        self.b_cafe = self.cuadro("weather-few-clouds-symbolic", "Awake", self.cafe_cambiar)
        pequenos.pack_start(self.b_cafe, True, True, 0)
        self.b_noche = self.cuadro("night-light-symbolic", "Night", self.noche_cambiar)
        pequenos.pack_start(self.b_noche, True, True, 0)
        self.b_perf = self.cuadro("power-profile-performance-symbolic", "Turbo", self.perf_cambiar)
        pequenos.pack_start(self.b_perf, True, True, 0)

        # Display
        self.s_brillo = self.deslizador(panel, "Display", "display-brightness-symbolic", self.brillo_poner)
        # Sound
        self.s_vol = self.deslizador(panel, "Sound", "audio-volume-high-symbolic", self.vol_poner, self.vol_silenciar)
        # Music
        mus = Gtk.Box(spacing=10); mus.get_style_context().add_class("tile"); panel.pack_start(mus, False, False, 0)
        ic = Gtk.Image.new_from_icon_name("audio-x-generic-symbolic", Gtk.IconSize.DND); mus.pack_start(ic, False, False, 0)
        tx = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.l_tema = Gtk.Label(xalign=0); self.l_tema.get_style_context().add_class("titulo")
        self.l_tema.set_ellipsize(3); self.l_tema.set_max_width_chars(22)
        self.l_artista = Gtk.Label(xalign=0); self.l_artista.get_style_context().add_class("sub")
        self.l_artista.set_ellipsize(3); self.l_artista.set_max_width_chars(22)
        tx.pack_start(self.l_tema, False, False, 0); tx.pack_start(self.l_artista, False, False, 0)
        mus.pack_start(tx, True, True, 0)
        for icono, accion in (("media-playback-start-symbolic", "play-pause"), ("media-skip-forward-symbolic", "next")):
            b = Gtk.Button.new_from_icon_name(icono, Gtk.IconSize.LARGE_TOOLBAR)
            b.get_style_context().add_class("plano")
            b.connect("clicked", lambda _b, a=accion: (run("playerctl", a), GLib.timeout_add(400, self.leer)))
            mus.pack_start(b, False, False, 0)

        self.set_default_size(340, -1)
        self.leer()
        self.colocar()
        self.show_all()
        self.present()
        GLib.timeout_add_seconds(2, self.leer)

    # --- pieces
    def interruptor(self, caja, icono, nombre, accion, extra=None):
        f = Gtk.Box(spacing=10); caja.pack_start(f, False, False, 0)
        b = Gtk.Button(); b.set_image(Gtk.Image.new_from_icon_name(icono, Gtk.IconSize.MENU))
        b.get_style_context().add_class("circulo"); b.connect("clicked", lambda *_: accion())
        f.pack_start(b, False, False, 0)
        t = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        a = Gtk.Label(label=nombre, xalign=0); a.get_style_context().add_class("titulo")
        s = Gtk.Label(xalign=0); s.get_style_context().add_class("sub")
        s.set_ellipsize(3); s.set_max_width_chars(14)
        t.pack_start(a, False, False, 0); t.pack_start(s, False, False, 0); f.pack_start(t, True, True, 0)
        if extra:
            r = Gtk.Button(); r.set_image(Gtk.Image.new_from_icon_name("view-refresh-symbolic", Gtk.IconSize.MENU))
            r.get_style_context().add_class("circulo"); r.set_tooltip_text("Reactivar Wi‑Fi (tras usar modo monitor)")
            r.connect("clicked", lambda *_: extra())
            f.pack_start(r, False, False, 0)
        return b, s
    def cuadro(self, icono, nombre, accion):
        b = Gtk.Button(); b.get_style_context().add_class("cuadro")
        c = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        c.pack_start(Gtk.Image.new_from_icon_name(icono, Gtk.IconSize.LARGE_TOOLBAR), False, False, 0)
        l = Gtk.Label(label=nombre); l.get_style_context().add_class("titulo"); c.pack_start(l, False, False, 0)
        b.add(c); b.connect("clicked", accion)
        return b
    def deslizador(self, panel, nombre, icono, cambio, clic_icono=None):
        caja = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        caja.get_style_context().add_class("tile"); panel.pack_start(caja, False, False, 0)
        l = Gtk.Label(label=nombre, xalign=0); l.get_style_context().add_class("titulo"); caja.pack_start(l, False, False, 0)
        f = Gtk.Box(spacing=8); caja.pack_start(f, False, False, 0)
        b = Gtk.Button.new_from_icon_name(icono, Gtk.IconSize.MENU); b.get_style_context().add_class("plano")
        if clic_icono: b.connect("clicked", lambda *_: clic_icono())
        f.pack_start(b, False, False, 0)
        s = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
        s.set_draw_value(False); s.set_hexpand(True)
        s.connect("value-changed", lambda w: getattr(self, "_leyendo", False) or cambio(int(w.get_value())))
        f.pack_start(s, True, True, 0)
        s._icono = b
        return s

    # --- state
    def leer(self):
        # Gather state in a background thread so the window never freezes.
        if getattr(self, "_cargando", False):
            return True
        self._cargando = True
        threading.Thread(target=self._leer_worker, daemon=True).start()
        return True
    def _leer_worker(self):
        d = {}
        try:
            d["wifi_on"] = sh("nmcli", "radio", "wifi") == "enabled"
            name = ""
            for l in sh("nmcli", "-t", "-f", "active,ssid", "dev", "wifi").splitlines():
                if l.startswith("yes:"): name = l[4:]; break
            d["wifi_name"] = name
            if shutil.which("bluetoothctl"):
                d["bt_avail"] = True
                d["bt_on"] = "Powered: yes" in sh("bluetoothctl", "show")
            else:
                d["bt_avail"] = False; d["bt_on"] = False
            d["dnd"] = sh("xfconf-query", "-c", "xfce4-notifyd", "-p", "/do-not-disturb") == "true"
            try:
                act, mx = int(sh("brightnessctl", "g")), int(sh("brightnessctl", "m"))
                d["bri"] = round(act * 100 / mx)
            except Exception:
                d["bri"] = None
            v = sh("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")   # "Volume: 0.40 [MUTED]"
            try:
                d["vol"] = round(float(v.split()[1]) * 100)
            except Exception:
                d["vol"] = None
            d["muted"] = "MUTED" in v
            t = sh("playerctl", "metadata", "--format", "{{title}}|{{artist}}")
            tema, _, art = t.partition("|")
            d["tema"] = tema; d["art"] = art
        except Exception:
            pass
        GLib.idle_add(self._aplicar, d)
    def _aplicar(self, d):
        self._leyendo = True
        try:
            self.marcar(self.b_wifi, d.get("wifi_on", False))
            self.l_wifi.set_text(d.get("wifi_name") if d.get("wifi_on") and d.get("wifi_name")
                                 else ("On" if d.get("wifi_on") else "Off"))
            if d.get("bt_avail"):
                self.marcar(self.b_bt, d.get("bt_on", False))
                self.l_bt.set_text("On" if d.get("bt_on") else "Off")
            else:
                self.l_bt.set_text("Unavailable")
            self.marcar(self.b_dnd, d.get("dnd", False))
            self.marcar(self.b_cafe, os.path.exists(os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "dartz-cafe.pid")))
            self.marcar(self.b_noche, os.path.exists(os.path.expanduser("~/.config/dartzos-noche")))
            self.marcar(self.b_perf, os.path.exists(os.path.expanduser("~/.config/dartzos-rendimiento")))
            if d.get("bri") is not None: self.s_brillo.set_value(d["bri"])
            if d.get("vol") is not None: self.s_vol.set_value(d["vol"])
            self.s_vol._icono.set_image(Gtk.Image.new_from_icon_name(
                "audio-volume-muted-symbolic" if d.get("muted") else "audio-volume-high-symbolic", Gtk.IconSize.MENU))
            self.l_tema.set_text(d.get("tema") or "Music")
            self.l_artista.set_text(d.get("art") or ("Nothing playing" if not d.get("tema") else ""))
        except Exception:
            pass
        self._leyendo = False
        self._cargando = False
        return False
    def marcar(self, b, on):
        c = b.get_style_context(); (c.add_class if on else c.remove_class)("on")

    # --- actions
    def wifi_cambiar(self):
        run("nmcli", "radio", "wifi", "off" if sh("nmcli", "radio", "wifi") == "enabled" else "on"); GLib.timeout_add(800, self.leer)
    def wifi_reparar(self):
        # Recover normal Wi-Fi after monitor mode (airmon-ng / aircrack).
        self.l_wifi.set_text("Reactivando…")
        run("sudo", "-n", "/usr/local/sbin/dartz-wifi-reset")
        GLib.timeout_add_seconds(4, self.leer)
    def bt_cambiar(self):
        if not shutil.which("bluetoothctl"): return
        on = "Powered: yes" in sh("bluetoothctl", "show")
        run("bluetoothctl", "power", "off" if on else "on")
        # Remember the choice so it survives a reboot
        try:
            m = os.path.expanduser("~/.config/dartzos-bluetooth")
            if on:  # we are turning it OFF
                open(m, "w").write("off")
            elif os.path.exists(m):  # turning it ON -> forget the "off"
                os.remove(m)
        except Exception:
            pass
        GLib.timeout_add(800, self.leer)
    def dnd_cambiar(self, *_):
        on = sh("xfconf-query", "-c", "xfce4-notifyd", "-p", "/do-not-disturb") == "true"
        run("xfconf-query", "-c", "xfce4-notifyd", "-p", "/do-not-disturb", "-n", "-t", "bool", "-s", "false" if on else "true")
        GLib.timeout_add(300, self.leer)
    def cafe_cambiar(self, *_):
        run("dartz-cafe"); GLib.timeout_add(600, self.leer)
    def noche_cambiar(self, *_):
        run("dartz-noche"); GLib.timeout_add(300, self.leer)
    def perf_cambiar(self, *_):
        run("dartz-rendimiento"); GLib.timeout_add(500, self.leer)
    def brillo_poner(self, v):
        run("brightnessctl", "-q", "set", f"{max(v, 3)}%")
    def vol_poner(self, v):
        run("wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{v/100:.2f}")
    def vol_silenciar(self):
        run("wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"); GLib.timeout_add(300, self.leer)

    def colocar(self):
        d = Gdk.Display.get_default()
        m = d.get_monitor_at_point(*d.get_default_seat().get_pointer().get_position()[1:3])
        g, wa = m.get_geometry(), m.get_workarea()
        w = self.get_preferred_width()[1]
        self.move(g.x + g.width - w - 10, wa.y + 6)
    def salir(self):
        try: os.remove(PID)
        except Exception: pass
        Gtk.main_quit()

GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, lambda *a: (Gtk.main_quit(), False)[1])
Centro()
Gtk.main()
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-escala")"
cat > "/usr/local/bin/dartz-escala" <<'DZ_FIN'
#!/bin/bash
# Ajusta el tamaño de todo según la pantalla: x2 en pantallas Retina, x1 en el resto.
# Así DartzOS se ve bien en el MacBook y en cualquier otro ordenador.
sleep 1
L=$(xrandr --query 2>/dev/null | awk '/ connected/ && /[0-9]+mm x [0-9]+mm/ {for(i=1;i<=NF;i++){if($i ~ /^[0-9]+x[0-9]+\+/){split($i,a,"x"); w=a[1]} if($i ~ /mm$/ && !mm){mm=$i}} print w, mm+0; exit}')
PX=${L% *}; MM=${L#* }
ESCALA=1
if [ -n "$PX" ] && [ -n "$MM" ] && [ "$MM" -gt 0 ]; then
  DPI=$(( PX * 254 / (MM * 10) ))
  [ "$DPI" -gt 170 ] && ESCALA=2
fi
xfconf-query -c xsettings -p /Gdk/WindowScalingFactor -n -t int -s $ESCALA
xfconf-query -c xsettings -p /Gtk/CursorThemeSize -n -t int -s $((24*ESCALA))
T=$(xfconf-query -c xfwm4 -p /general/theme 2>/dev/null)
B=${T%-xhdpi}; B=${B%-hdpi}
if [ $ESCALA = 2 ]; then
  for v in "$B-xhdpi" "$B-hdpi" Default-xhdpi; do [ -d "/usr/share/themes/$v/xfwm4" ] && { xfconf-query -c xfwm4 -p /general/theme -s "$v"; break; }; done
else
  [ -d "/usr/share/themes/$B/xfwm4" ] && xfconf-query -c xfwm4 -p /general/theme -s "$B" || xfconf-query -c xfwm4 -p /general/theme -s Default
fi

# Apps que no hacen caso de lo anterior (Zoom): se lo decimos en su propia configuracion
Z="$HOME/.config/zoomus.conf"
if [ -f "$Z" ]; then
  grep -q '^\[General\]' "$Z" || sed -i '1i [General]' "$Z"
  sed -i '/^autoScale=/d; /^scaleFactor=/d' "$Z"
  sed -i "/^\[General\]/a autoScale=false\nscaleFactor=$ESCALA" "$Z"
fi

# App de Claude: con la grafica Intel de los Mac antiguos dibuja una linea; sin aceleracion va bien
for D in /usr/share/applications/*claude*.desktop; do
  [ -f "$D" ] || continue
  grep -q '^Exec=.*claude-desktop' "$D" || continue
  mkdir -p "$HOME/.local/share/applications"
  sed 's|^\(Exec=[^ ]*claude-desktop\)|\1 --disable-gpu|' "$D" > "$HOME/.local/share/applications/$(basename "$D")"
done
dartz-scroll aplicar 2>/dev/null

# Fondo en cualquier pantalla (al usar el USB en otro ordenador la pantalla tiene otro nombre)
ACTUAL=$(xfconf-query -c xfce4-desktop -l -v 2>/dev/null | awk '/last-image/ && $2 !~ /desktop-base/ {print $2; exit}')
[ -f "$ACTUAL" ] || ACTUAL=/usr/share/backgrounds/dartzos/noche.jpg
for M in $(xrandr --listmonitors 2>/dev/null | awk 'NR>1{print $4}'); do
  P="/backdrop/screen0/monitor$M/workspace0/last-image"
  V=$(xfconf-query -c xfce4-desktop -p "$P" 2>/dev/null)
  if [ -z "$V" ] || echo "$V" | grep -q desktop-base; then
    xfconf-query -c xfce4-desktop -p "$P" -n -t string -s "$ACTUAL"
    xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$M/workspace0/image-style" -n -t int -s 5
  fi
done
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-fondo")"
cat > "/usr/local/bin/dartz-fondo" <<'DZ_FIN'
#!/bin/bash
# Primera vez de cada usuario: fondo de pantalla y atajos de teclado tipo Mac
MARCA="$HOME/.config/dartzos-preparado"
[ -f "$MARCA" ] && exit 0
sleep 3
FONDO=/usr/share/backgrounds/dartzos/noche.jpg
[ -f "$FONDO" ] || FONDO=/usr/share/backgrounds/dartzos/fondo.png
if [ ! -f "$HOME/.config/dartzos-fondo-puesto" ]; then
for M in $(xrandr --listmonitors 2>/dev/null | awk 'NR>1{print $4}') 0 eDP-1 eDP1; do
  xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$M/workspace0/last-image" -n -t string -s "$FONDO" 2>/dev/null
  xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$M/workspace0/image-style" -n -t int -s 5 2>/dev/null
done
for P in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep last-image); do
  xfconf-query -c xfce4-desktop -p "$P" -s "$FONDO"
done
mkdir -p "$HOME/.config" && touch "$HOME/.config/dartzos-fondo-puesto"
fi
# Atajos como en el Mac (la tecla ⌘ es "Super")
K="xfconf-query -c xfce4-keyboard-shortcuts -n -t string"
$K -p "/commands/custom/<Super>space" -s "xfce4-popup-whiskermenu"
# Con Mayus, el 3/4/5 se convierte en otra tecla segun el teclado: · $ % (espanol) o # $ % (ingles)
for T in 3 numbersign periodcentered; do
  $K -p "/commands/custom/<Shift><Super>$T" -s "dartz-captura completa"
  $K -p "/commands/custom/<Primary><Shift><Super>$T" -s "dartz-captura completa copiar"
done
for T in 4 dollar; do
  $K -p "/commands/custom/<Shift><Super>$T" -s "dartz-captura zona"
  $K -p "/commands/custom/<Primary><Shift><Super>$T" -s "dartz-captura zona copiar"
done
for T in 5 percent; do
  $K -p "/commands/custom/<Shift><Super>$T" -s "dartz-captura ventana"
done
$K -p "/commands/custom/<Super>t" -s "xfce4-terminal"
$K -p "/commands/custom/<Super>e" -s "thunar"
$K -p "/commands/custom/<Primary><Super>q" -s "xflock4"
# ⌘C copiar, ⌘V pegar, ⌘X cortar, ⌘A todo, ⌘Z deshacer, ⌘F buscar, ⌘S guardar, ⌘W cerrar pestana, ⌘N nueva ventana
for L in c v x a z f s w n; do
  $K -p "/commands/custom/<Super>$L" -s "dartz-tecla $L"
done
$K -p "/xfwm4/custom/<Primary><Super>f" -s "fullscreen_key"
# Colocar ventanas como Rectangle en el Mac: ctrl + ⌥ + flechas (mitades) y U I J K (esquinas)
$K -p "/xfwm4/custom/<Primary><Alt>Left"  -s "tile_left_key"
$K -p "/xfwm4/custom/<Primary><Alt>Right" -s "tile_right_key"
$K -p "/xfwm4/custom/<Primary><Alt>Up"    -s "tile_up_key"
$K -p "/xfwm4/custom/<Primary><Alt>Down"  -s "tile_down_key"
$K -p "/xfwm4/custom/<Primary><Alt>u" -s "tile_up_left_key"
$K -p "/xfwm4/custom/<Primary><Alt>i" -s "tile_up_right_key"
$K -p "/xfwm4/custom/<Primary><Alt>j" -s "tile_down_left_key"
$K -p "/xfwm4/custom/<Primary><Alt>k" -s "tile_down_right_key"
$K -p "/xfwm4/custom/<Primary><Alt>Return" -s "maximize_window_key"
$K -p "/xfwm4/custom/<Super>q" -s "close_window_key"
$K -p "/xfwm4/custom/<Super>m" -s "hide_window_key"
$K -p "/xfwm4/custom/<Super>Tab" -s "cycle_windows_key"
# Sin el indicador azul de "metodo de entrada" (ibus/fcitx) que meten algunas apps
[ -f "$HOME/.xinputrc" ] || echo "run_im none" > "$HOME/.xinputrc"
# Favoritos de la barra lateral de Archivos, como en el Finder
B="$HOME/.config/gtk-3.0/bookmarks"
if [ ! -s "$B" ]; then
  xdg-user-dirs-update 2>/dev/null
  mkdir -p "$HOME/.config/gtk-3.0"
  for d in DESKTOP DOCUMENTS DOWNLOAD PICTURES MUSIC VIDEOS; do
    P=$(xdg-user-dir $d 2>/dev/null); [ -n "$P" ] && [ "$P" != "$HOME" ] && mkdir -p "$P" && echo "file://$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1]))' "$P")" >> "$B"
  done
fi
# Atajos estilo Windows (Alt+Tab, Ctrl para copiar/pegar); sobrescribe cualquier atajo de arriba
dartz-atajos 2>/dev/null
mkdir -p "$HOME/.config" && touch "$MARCA"
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-fondo-diario")"
cat > "/usr/local/bin/dartz-fondo-diario" <<'DZ_FIN'
#!/bin/bash
# DartzOS: daily wallpaper from real photos (Bing photo of the day), like Chrome.
#   dartz-fondo-diario          -> turn on/off (what the menu button does)
#   dartz-fondo-diario now      -> fetch a new photo right now
#   dartz-fondo-diario aplicar  -> at login: if on and not done today, fetch one
#   dartz-fondo-diario state    -> prints on/off
M="$HOME/.config/dartzos-fondo-diario"
DIR="$HOME/.local/share/dartzos"
IMG="$DIR/fondo-diario.jpg"
STAMP="$DIR/fondo-diario.fecha"
U="$HOME/.config/systemd/user"

set_wall(){
  local img="$1"
  for Mo in $(xrandr --listmonitors 2>/dev/null | awk 'NR>1{print $NF}'); do
    xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$Mo/workspace0/last-image" -n -t string -s "$img" 2>/dev/null
    xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$Mo/workspace0/image-style" -n -t int -s 5 2>/dev/null
  done
  for P in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep last-image); do
    xfconf-query -c xfce4-desktop -p "$P" -s "$img" 2>/dev/null
  done
}

fetch_now(){
  command -v curl >/dev/null 2>&1 || return 1
  mkdir -p "$DIR"
  local url
  url=$(curl -fsS --max-time 15 "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=en-US" \
        | grep -o '"url":"[^"]*"' | head -1 | sed -e 's/.*"url":"//' -e 's/"$//' -e 's/\\//g')
  [ -n "$url" ] || return 1
  case "$url" in /*) url="https://www.bing.com$url";; esac
  curl -fsS --max-time 40 -o "$IMG.tmp" "$url" || { rm -f "$IMG.tmp"; return 1; }
  mv "$IMG.tmp" "$IMG"
  date +%F > "$STAMP"
  set_wall "$IMG"
}

enable_timer(){
  mkdir -p "$U"
  cat > "$U/dartz-fondo-diario.service" <<'EOF'
[Unit]
Description=DartzOS daily wallpaper
[Service]
Type=oneshot
ExecStart=/usr/local/bin/dartz-fondo-diario now
EOF
  cat > "$U/dartz-fondo-diario.timer" <<'EOF'
[Unit]
Description=DartzOS daily wallpaper timer
[Timer]
OnCalendar=*-*-* 09:00:00
Persistent=true
[Install]
WantedBy=timers.target
EOF
  systemctl --user daemon-reload 2>/dev/null
  systemctl --user enable --now dartz-fondo-diario.timer 2>/dev/null
}
disable_timer(){ systemctl --user disable --now dartz-fondo-diario.timer 2>/dev/null; }

case "${1:-toggle}" in
  state|estado) [ -e "$M" ] && echo on || echo off ;;
  now|ahora)
    fetch_now && notify-send -i preferences-desktop-wallpaper "Wallpaper" "New photo of the day." 2>/dev/null \
      || notify-send -i dialog-warning "Wallpaper" "Couldn't fetch today's photo (no internet?)." 2>/dev/null
    ;;
  aplicar|apply)
    [ -e "$M" ] || exit 0
    [ "$(cat "$STAMP" 2>/dev/null)" = "$(date +%F)" ] && exit 0
    fetch_now
    ;;
  on)
    mkdir -p "$HOME/.config"; touch "$M"; enable_timer
    if fetch_now; then
      notify-send -i preferences-desktop-wallpaper "Daily wallpaper on" "A new real photo every day." 2>/dev/null
    else
      notify-send -i preferences-desktop-wallpaper "Daily wallpaper on" "It'll update as soon as you're online." 2>/dev/null
    fi
    ;;
  off)
    rm -f "$M"; disable_timer
    notify-send -i preferences-desktop-wallpaper "Daily wallpaper off" "Your wallpaper won't change on its own." 2>/dev/null
    ;;
  *)
    if [ -e "$M" ]; then "$0" off; else "$0" on; fi
    ;;
esac
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-instalar")"
cat > "/usr/local/bin/dartz-instalar" <<'DZ_FIN'
#!/bin/bash
# Opens the DartzOS installer (to put it on a computer's disk)
SQ=$(find /run/live -name filesystem.squashfs 2>/dev/null | head -1)
if [ -z "$SQ" ]; then
  zenity --error --text="Can't find DartzOS. Did you boot from the USB?" 2>/dev/null
  exit 1
fi
exec sudo -E sh -c "mkdir -p /run/dartzos && ln -sf '$SQ' /run/dartzos/filesystem.squashfs && calamares"
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-noche")"
cat > "/usr/local/bin/dartz-noche" <<'DZ_FIN'
#!/bin/bash
# DartzOS: night light (warmer, more amber screen for the evening/night)
#   dartz-noche          -> turn on / off
#   dartz-noche aplicar  -> re-apply the saved state (when the session starts)
#   dartz-noche estado   -> prints on/off
MARCA="$HOME/.config/dartzos-noche"
CALIDO="1.0:0.68:0.42"
NORMAL="1:1:1"

poner() {
    for S in $(xrandr --query 2>/dev/null | awk '/ connected/{print $1}'); do
        xrandr --output "$S" --gamma "$1" 2>/dev/null
    done
}

case "${1:-cambiar}" in
    estado)  [ -e "$MARCA" ] && echo on || echo off ;;
    aplicar) [ -e "$MARCA" ] && poner "$CALIDO" ;;
    *)
        if [ -e "$MARCA" ]; then
            rm -f "$MARCA"; poner "$NORMAL"
        else
            mkdir -p "$HOME/.config"; touch "$MARCA"; poner "$CALIDO"
        fi ;;
esac
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-pantallas")"
cat > "/usr/local/bin/dartz-pantallas" <<'DZ_FIN'
#!/bin/bash
# DartzOS Displays / Pantallas — segunda pantalla fácil (DisplayPort o HDMI).
#   dartz-pantallas            -> menú (Extender / Duplicar / Ajustar)
#   dartz-pantallas extender   -> portátil + externa a la derecha, con fondo en las dos
#   dartz-pantallas espejo     -> la misma imagen en las dos
#   dartz-pantallas fondo      -> pone el fondo en todas las pantallas (al iniciar sesión)
#   dartz-pantallas ajustes    -> abre la ventana de ajustes de pantalla

internal(){ xrandr 2>/dev/null | awk '/ connected/ && ($1 ~ /eDP|LVDS/){print $1; exit}'; }
externals(){ local i; i=$(internal); xrandr 2>/dev/null | awk '/ connected/{print $1}' | grep -v -x "$i"; }

poner_fondo(){
  # Copia el fondo que YA usas a las pantallas que no tengan ninguno (p.ej. una externa
  # recién conectada). NUNCA cambia el fondo de una pantalla que ya tiene uno: así no te
  # borra el tuyo.
  local ref p v M prop cur
  ref=$(for p in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep last-image); do
          v=$(xfconf-query -c xfce4-desktop -p "$p" 2>/dev/null)
          if [ -f "$v" ]; then echo "$v"; break; fi
        done)
  [ -n "$ref" ] || return 0   # si no hay ninguno válido todavía, no tocamos nada
  for M in $(xrandr --listmonitors 2>/dev/null | awk 'NR>1{print $NF}'); do
    prop="/backdrop/screen0/monitor$M/workspace0/last-image"
    cur=$(xfconf-query -c xfce4-desktop -p "$prop" 2>/dev/null)
    [ -f "$cur" ] && continue   # esa pantalla ya tiene fondo: respetarlo
    xfconf-query -c xfce4-desktop -p "$prop" -n -t string -s "$ref" 2>/dev/null \
      || xfconf-query -c xfce4-desktop -p "$prop" -s "$ref" 2>/dev/null
    xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$M/workspace0/image-style" -n -t int -s 5 2>/dev/null
  done
}

fijar_dock(){
  command -v plank >/dev/null 2>&1 || return 0
  dconf write /net/launchpad/plank/docks/dock1/monitor "''" 2>/dev/null
  dconf write /net/launchpad/plank/docks/dock1/position "'bottom'" 2>/dev/null
  pkill -x plank 2>/dev/null || killall plank 2>/dev/null; sleep 1; setsid plank >/dev/null 2>&1 &
}

extender(){
  local INT EXT prev
  INT=$(internal); [ -n "$INT" ] || INT=$(xrandr 2>/dev/null | awk '/ connected/{print $1; exit}')
  xrandr --output "$INT" --auto --primary 2>/dev/null
  prev="$INT"
  for EXT in $(externals); do
    xrandr --output "$EXT" --auto --right-of "$prev" 2>/dev/null
    prev="$EXT"
  done
  sleep 1; poner_fondo; fijar_dock
  notify-send -i preferences-desktop-display "Pantallas" "Extendido. Arrastra ventanas a la otra pantalla." 2>/dev/null
}

espejo(){
  local INT EXT
  INT=$(internal); [ -n "$INT" ] || INT=$(xrandr 2>/dev/null | awk '/ connected/{print $1; exit}')
  for EXT in $(externals); do xrandr --output "$EXT" --auto --same-as "$INT" 2>/dev/null; done
  sleep 1; poner_fondo; fijar_dock
  notify-send -i preferences-desktop-display "Pantallas" "Misma imagen en las dos pantallas." 2>/dev/null
}

solo_externa(){
  local EXT o
  EXT=$(externals | head -1)
  if [ -z "$EXT" ]; then
    notify-send -i dialog-warning "Pantallas" "Conecta una pantalla externa primero." 2>/dev/null; return; fi
  xrandr --output "$EXT" --auto --primary 2>/dev/null
  for o in $(xrandr 2>/dev/null | awk '/ connected/{print $1}'); do
    [ "$o" = "$EXT" ] || xrandr --output "$o" --off 2>/dev/null
  done
  sleep 1; poner_fondo; fijar_dock
  notify-send -i preferences-desktop-display "Pantallas" "Solo la pantalla externa. Ya puedes cerrar la tapa." 2>/dev/null
}

solo_portatil(){
  local INT o
  INT=$(internal); [ -n "$INT" ] || INT=$(xrandr 2>/dev/null | awk '/ connected/{print $1; exit}')
  for o in $(externals); do xrandr --output "$o" --off 2>/dev/null; done
  xrandr --output "$INT" --auto --primary 2>/dev/null
  sleep 1; poner_fondo; fijar_dock
  notify-send -i preferences-desktop-display "Pantallas" "Solo la pantalla del portátil." 2>/dev/null
}

case "${1:-menu}" in
  extender|extend) extender ;;
  espejo|mirror)   espejo ;;
  solo-externa|only-external) solo_externa ;;
  solo-portatil|only-laptop)  solo_portatil ;;
  fondo)           poner_fondo ;;
  ajustes|settings) xfce4-display-settings ;;
  *)
    op=$(zenity --list --title="Pantallas / Displays" --width=400 --height=360 \
         --text="¿Qué hago con las pantallas?" --column="Opción" \
         "Extender (más escritorio)" "Duplicar (misma imagen)" \
         "Solo la pantalla externa" "Solo el portátil" "Ajustar a mano" 2>/dev/null) || exit 0
    case "$op" in
      "Solo la pantalla externa") solo_externa ;;
      "Solo el portátil")         solo_portatil ;;
      Extender*) extender ;;
      Duplicar*) espejo ;;
      Ajustar*)  xfce4-display-settings ;;
    esac ;;
esac
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-perf")"
cat > "/usr/local/bin/dartz-perf" <<'DZ_FIN'
#!/bin/bash
# Switches the computer between performance and power-saving.
# Used by the Control Center "Turbo" button and the GeForce NOW launcher.
case "$1" in
  on)  G=performance; command -v tlp >/dev/null 2>&1 && tlp ac    >/dev/null 2>&1 ;;
  off) G=powersave;   command -v tlp >/dev/null 2>&1 && tlp start >/dev/null 2>&1 ;;
  *) echo "usage: dartz-perf on|off"; exit 1 ;;
esac
for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -w "$f" ] && echo "$G" > "$f" 2>/dev/null
done
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-rendimiento")"
cat > "/usr/local/bin/dartz-rendimiento" <<'DZ_FIN'
#!/bin/bash
# Performance ("Turbo") toggle for DartzOS.
#   dartz-rendimiento          -> turn it on/off (what the Control Center button does)
#   dartz-rendimiento state    -> prints on/off
#   dartz-rendimiento reset     -> back to power-saving (runs at login, after a shutdown)
M="$HOME/.config/dartzos-rendimiento"
case "${1:-toggle}" in
  state|estado) [ -e "$M" ] && echo on || echo off ;;
  on)
    mkdir -p "$HOME/.config"; touch "$M"
    sudo -n /usr/local/bin/dartz-perf on 2>/dev/null || true
    notify-send -i power-profile-performance "Turbo on" "Full performance. Uses more battery." 2>/dev/null
    ;;
  off)
    rm -f "$M"
    sudo -n /usr/local/bin/dartz-perf off 2>/dev/null || true
    notify-send -i power-profile-balanced "Turbo off" "Back to battery saving." 2>/dev/null
    ;;
  reset)
    # At login (after a shutdown) always start in saving mode
    rm -f "$M"
    sudo -n /usr/local/bin/dartz-perf off 2>/dev/null || true
    ;;
  *)
    if [ -e "$M" ]; then "$0" off; else "$0" on; fi
    ;;
esac
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-scroll")"
cat > "/usr/local/bin/dartz-scroll" <<'DZ_FIN'
#!/bin/bash
# Trackpad scroll speed, with a little slider. Applies instantly and is remembered.
#   dartz-scroll          -> opens the little window
#   dartz-scroll aplicar  -> sets the saved speed (done automatically at login)
F="$HOME/.config/dartzos-scroll"
TP=$(xinput list --name-only 2>/dev/null | grep -i -m1 -E 'touchpad|bcm5974|trackpad')
[ -n "$TP" ] || { [ "$1" = aplicar ] || zenity --error --text="Can't find the trackpad"; exit 0; }
poner() { xinput set-prop "$TP" "libinput Scrolling Pixel Distance" "$1" 2>/dev/null; }
if [ "$1" = aplicar ]; then
  [ -f "$F" ] && poner "$(cat "$F")"
  exit 0
fi
# Slider: 1 = very slow ... 10 = very fast  (translated to distance: more distance = slower)
ACT=$(cat "$F" 2>/dev/null || echo 90)
NIVEL=$(( (200 - ACT) / 19 )); [ $NIVEL -lt 1 ] && NIVEL=1; [ $NIVEL -gt 10 ] && NIVEL=10
NIVEL=$(zenity --scale --title="Trackpad scroll" --text="Scroll speed (move it and test in another window)\n1 = slow   ·   10 = fast" \
        --min-value=1 --max-value=10 --value=$NIVEL --step=1 --print-partial 2>/dev/null | tail -1) || exit 0
[ -n "$NIVEL" ] || exit 0
D=$(( 200 - NIVEL * 19 ))
poner "$D"; mkdir -p "$HOME/.config"; echo "$D" > "$F"
notify-send -i input-touchpad "Scroll" "Speed $NIVEL/10 saved"
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/dartz-tecla")"
cat > "/usr/local/bin/dartz-tecla" <<'DZ_FIN'
#!/bin/sh
# ⌘ + letra como en el Mac: convierte ⌘C, ⌘V... en Ctrl+C, Ctrl+V...
# En el terminal, copiar y pegar son Ctrl+Mayus+C / V (Ctrl+C sirve para parar programas).
k="$1"
clase=$(xdotool getactivewindow getwindowclassname 2>/dev/null)
tecla="ctrl+$k"
case "$clase" in
  *[Tt]erminal*) case "$k" in c|v) tecla="ctrl+shift+$k" ;; esac ;;
esac
exec xdotool key --clearmodifiers "$tecla"
DZ_FIN
mkdir -p "$(dirname "/usr/local/bin/geforce-now")"
cat > "/usr/local/bin/geforce-now" <<'DZ_FIN'
#!/bin/bash
# DartzOS GeForce NOW: opens GeForce NOW in the best quality it can,
# using hardware video decoding on the GPU (much smoother on old laptops).
# If a second screen is connected, it opens there in fullscreen.
URL="https://play.geforcenow.com/"
PROFILE="$HOME/.config/dartz-gfn"
mkdir -p "$PROFILE"

# GeForce NOW on Linux needs a Chrome/Chromium-based browser
BIN=""
for c in google-chrome google-chrome-stable chromium chromium-browser brave-browser microsoft-edge; do
  command -v "$c" >/dev/null 2>&1 && { BIN="$c"; break; }
done
if [ -z "$BIN" ]; then
  zenity --error --width=430 --text="GeForce NOW needs Google Chrome.\n\nInstall it from the menu → Install Google Chrome, then open GeForce NOW again." 2>/dev/null
  exit 1
fi

# If there's an external monitor, open the game on it (positioned + fullscreen there)
POS=()
geo=$(xrandr 2>/dev/null | awk '/ connected/ && $1 !~ /eDP|LVDS/ {
        for(i=1;i<=NF;i++) if($i ~ /^[0-9]+x[0-9]+\+[0-9]+\+[0-9]+$/){print $i; exit}}')
if [ -n "$geo" ]; then
  res=${geo%%+*}; W=${res%x*}; H=${res#*x}
  rest=${geo#*+}; X=${rest%%+*}; Y=${rest#*+}
  POS=(--window-position="$X,$Y" --window-size="$W,$H")
fi

# Turn the desktop compositor off during play → less lag/stutter on an old GPU (restored on exit)
# (Turbo/CPU performance is NOT forced here — use the Turbo button yourself if you want it.)
COMP=$(xfconf-query -c xfwm4 -p /general/use_compositing 2>/dev/null)
xfconf-query -c xfwm4 -p /general/use_compositing -s false 2>/dev/null

"$BIN" \
  --app="$URL" \
  --user-data-dir="$PROFILE" \
  --start-fullscreen \
  "${POS[@]}" \
  --ignore-gpu-blocklist \
  --enable-gpu-rasterization \
  --enable-zero-copy \
  --enable-features=VaapiVideoDecoder,VaapiVideoDecodeLinuxGL,CanvasOopRasterization \
  --disable-features=UseChromeOSDirectVideoDecoder \
  --use-gl=angle --use-angle=gl \
  >/dev/null 2>&1

# Restore the desktop effects when you close it
[ "$COMP" = "false" ] || xfconf-query -c xfwm4 -p /general/use_compositing -s true 2>/dev/null
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-actualizar")"
cat > "/usr/local/sbin/dartz-actualizar" <<'DZ_FIN'
#!/bin/bash
# Actualiza DartzOS a la ultima version SIN borrar tu cuenta ni tus archivos.
# Uso: sudo dartz-actualizar
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
curl -fsSL https://raw.githubusercontent.com/OleksiiPonochevnyi/DartzOS/HEAD/actualizar.sh -o /tmp/dartz-actualizar.sh \
  || { echo "No he podido descargar la actualizacion (¿hay internet?)"; exit 1; }
exec bash /tmp/dartz-actualizar.sh
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-copia")"
cat > "/usr/local/sbin/dartz-copia" <<'DZ_FIN'
#!/bin/bash
# Copia de seguridad de DartzOS: tu cuenta, tus archivos, tus apps y tus redes WiFi.
#   sudo dartz-copia guardar            -> guarda una copia en otro disco (BOOTCAMP, otro USB...)
#   sudo dartz-copia restaurar ARCHIVO  -> la recupera en un DartzOS recien grabado
set -uo pipefail
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
MODO="${1:-}"
META=/tmp/dartz-copia
PUNTO=/mnt/dartz-copia

dartz_disco() {   # el USB de DartzOS (para no guardar la copia en el mismo USB)
  lsblk -rpno NAME,TYPE,LABEL | awk '$2=="disk" && $3=="DartzOS"{print $1; exit}'
}

guardar() {
  U="${SUDO_USER:-}"
  if [ -z "$U" ] || [ "$U" = root ] || [ "$U" = dartz ]; then
    echo "Ejecutalo desde tu usuario:  sudo dartz-copia guardar"; exit 1; fi
  H=$(getent passwd "$U" | cut -d: -f6)
  echo "🐶 Copia de seguridad de DartzOS para $U"
  echo
  USB=$(dartz_disco)
  mapfile -t OPC < <(lsblk -rpno NAME,FSTYPE,LABEL,SIZE,TYPE | awk -v usb="$USB" '
     $5=="part" && $2 ~ /^(ntfs|exfat|vfat|ext4|btrfs)$/ && index($1, usb)!=1 && $3!="persistence" {print $1" "$2" "$3" "$4}')
  ELEGIDO="${2:-}"
  if [ -z "$ELEGIDO" ]; then   # si hay una particion BOOTCAMP (Windows del Mac), esa directamente
    for o in "${OPC[@]}"; do set -- $o; [ "${3:-}" = BOOTCAMP ] && ELEGIDO=$1; done
  fi
  if [ ${#OPC[@]} -eq 0 ]; then
    echo "❌ No encuentro ningún disco donde guardarla."
    echo "   Mete otro USB o disco (FAT32, exFAT o NTFS) y vuelve a probar."; exit 1; fi
  if [ -n "$ELEGIDO" ]; then
    DEV=$ELEGIDO; FS=$(lsblk -rno FSTYPE "$DEV" | head -1)
    echo "   Se guarda en $(lsblk -rno LABEL "$DEV" | head -1) ($DEV)"
  else
    echo "¿Dónde la guardo? (tiene que ser otro disco, no este USB)"
    i=1; for o in "${OPC[@]}"; do set -- $o; printf "  %d) %-10s %-6s %s (%s)\n" $i "${3:-sin-nombre}" "$2" "$1" "$4"; i=$((i+1)); done
    read -rp "Número: " N
    [[ "$N" =~ ^[0-9]+$ ]] && [ "$N" -ge 1 ] && [ "$N" -le ${#OPC[@]} ] || { echo "Número no válido"; exit 1; }
    set -- ${OPC[$((N-1))]}; DEV=$1; FS=$2
  fi
  mkdir -p "$PUNTO"; umount "$PUNTO" 2>/dev/null
  DESTINO=$(lsblk -rno MOUNTPOINT "$DEV" | head -1)
  if [ -z "$DESTINO" ]; then
    if [ "$FS" = ntfs ]; then mount -t ntfs3 "$DEV" "$PUNTO" 2>/dev/null || mount -t ntfs-3g "$DEV" "$PUNTO"
    else mount "$DEV" "$PUNTO"; fi || {
      echo "❌ No he podido abrir ese disco para escribir."
      [ "$FS" = ntfs ] && echo "   Si es la partición de Windows (BOOTCAMP): arranca Windows, desactiva el «Inicio rápido» y apágalo del todo."
      exit 1; }
    DESTINO=$PUNTO
  fi
  touch "$DESTINO/.dartz-prueba" 2>/dev/null && rm -f "$DESTINO/.dartz-prueba" || { echo "❌ Ese disco es de solo lectura."; exit 1; }

  echo "🐶 [1/3] Preparando (cuenta, apps, redes WiFi)..."
  rm -rf "$META"; mkdir -p "$META/apt/sources" "$META/apt/keys" "$META/red"
  {
    printf 'USUARIO=%q\n' "$U"
    printf 'UID_U=%q\n' "$(id -u "$U")"
    printf 'NOMBRE=%q\n' "$(getent passwd "$U" | cut -d: -f5 | cut -d, -f1)"
    printf 'GRUPOS=%q\n' "$(id -nG "$U" | tr ' ' ',')"
  } > "$META/cuenta.txt"
  grep "^$U:" /etc/shadow | cut -d: -f2 > "$META/clave.txt"; chmod 600 "$META/clave.txt"
  apt-mark showmanual > "$META/paquetes.txt" 2>/dev/null
  cp -a /etc/apt/sources.list.d/. "$META/apt/sources/" 2>/dev/null
  cp -a /etc/apt/trusted.gpg.d/. "$META/apt/keys/" 2>/dev/null
  mkdir -p "$META/apt/keyrings-usr" "$META/apt/keyrings-etc"
  for k in /usr/share/keyrings/*; do   # solo las llaves que no son de Debian (apps que instalaste)
    dpkg -S "$k" >/dev/null 2>&1 || cp -a "$k" "$META/apt/keyrings-usr/"
  done
  cp -a /etc/apt/keyrings/. "$META/apt/keyrings-etc/" 2>/dev/null
  cp -a /etc/NetworkManager/system-connections/. "$META/red/" 2>/dev/null
  cat /etc/dartzos/version > "$META/version.txt" 2>/dev/null
  TAM=$(du -sm --exclude="$H/.cache" --exclude="$H/.local/share/Trash" "$H" 2>/dev/null | cut -f1)
  LIBRE=$(df -Pm "$DESTINO" | awk 'NR==2{print $4}')
  echo "   Tu carpeta ocupa unos $TAM MB; en el disco hay $LIBRE MB libres."
  [ "$LIBRE" -gt "$TAM" ] || { echo "❌ No cabe. Libera espacio o borra Descargas grandes."; exit 1; }

  F="$DESTINO/DartzOS-copia-$U-$(date +%Y-%m-%d).tar"
  if command -v zstd >/dev/null; then COMP="zstd -T0 -3"; F="$F.zst"; else COMP="gzip -1"; F="$F.gz"; fi
  echo "🐶 [2/3] Guardando tus archivos (puede tardar unos minutos)..."
  sync
  TARCMD=(tar -cf - --exclude="home/$U/.cache" --exclude="home/$U/.local/share/Trash" \
          --exclude="home/$U/.config/google-chrome/*/Service Worker/CacheStorage" \
          -C /tmp dartz-copia -C / "home/$U")
  if [ "$FS" = vfat ]; then   # FAT32 no admite archivos de mas de 4 GB: se trocea
    "${TARCMD[@]}" 2>/dev/null | $COMP | split -b 3900M -d - "$F.parte-"
  else
    "${TARCMD[@]}" 2>/dev/null | $COMP > "$F"
  fi
  chmod 600 "$F"* 2>/dev/null   # lleva tu contraseña (cifrada) y las de tus WiFi
  sync; rm -rf "$META"
  echo "🐶 [3/3] Listo"
  echo
  echo "✅ Copia guardada en: $F"
  echo "$F" > /tmp/dartz-copia-ultima
  echo "   Ahora puedes grabar DartzOS nuevo con Etcher. Al arrancarlo, el asistente"
  echo "   te preguntará si tienes una copia: elige este archivo y todo volverá."
  [ "${DARTZ_NO_DESMONTAR:-}" ] || { [ "$DESTINO" = "$PUNTO" ] && umount "$PUNTO" 2>/dev/null; }
}

buscar() {   # encuentra la copia mas reciente en cualquier disco conectado (para el asistente)
  USB=$(dartz_disco)
  for d in $(lsblk -rpno NAME,FSTYPE,TYPE | awk '$3=="part" && $2 ~ /^(ntfs|exfat|vfat|ext4|btrfs)$/{print $1}'); do
    [ -n "$USB" ] && [[ "$d" == "$USB"* ]] && continue
    M=$(lsblk -rno MOUNTPOINT "$d" | head -1)
    if [ -z "$M" ]; then
      M="/mnt/dartz-busca/$(basename "$d")"; mkdir -p "$M"
      FS=$(lsblk -rno FSTYPE "$d" | head -1)
      if [ "$FS" = ntfs ]; then mount -o ro -t ntfs3 "$d" "$M" 2>/dev/null || mount -o ro -t ntfs-3g "$d" "$M" 2>/dev/null
      else mount -o ro "$d" "$M" 2>/dev/null; fi || { rmdir "$M"; continue; }
    fi
    ls -1t "$M"/DartzOS-copia-*.tar.* 2>/dev/null | grep -v '\.parte-0[1-9]' | head -1
  done | head -1
}

restaurar() {
  F="${2:-}"
  [ -n "$F" ] && [ -e "$F" ] || { echo "Uso: sudo dartz-copia restaurar ARCHIVO"; exit 1; }
  leer() {   # saca el contenido de la copia (sea entera o en trozos)
    if [[ "$F" == *.parte-* ]]; then cat "${F%.parte-*}".parte-*; else cat "$F"; fi |
      if [[ "$F" == *.zst* ]]; then zstd -dc -T0; else gzip -dc; fi
  }
  echo "10"; echo "# Leyendo la copia..."
  rm -rf "$META"; leer | tar -xf - -C /tmp dartz-copia || { echo "# ❌ La copia está dañada"; exit 1; }
  . "$META/cuenta.txt"
  echo "25"; echo "# Recreando tu cuenta ($USUARIO)..."
  if ! id "$USUARIO" >/dev/null 2>&1; then
    if getent passwd "$UID_U" >/dev/null; then useradd -M -s /bin/bash -c "$NOMBRE" "$USUARIO"
    else useradd -M -u "$UID_U" -s /bin/bash -c "$NOMBRE" "$USUARIO"; fi
  fi
  usermod -p "$(cat "$META/clave.txt")" "$USUARIO"
  for g in ${GRUPOS//,/ }; do getent group "$g" >/dev/null && usermod -aG "$g" "$USUARIO"; done
  echo "40"; echo "# Recuperando tus archivos..."
  leer | tar -xf - -C / "home/$USUARIO"
  chown -R "$USUARIO:" "/home/$USUARIO"
  echo "55"; echo "# Recuperando tus redes WiFi..."
  cp -a "$META/red/." /etc/NetworkManager/system-connections/ 2>/dev/null
  chmod 600 /etc/NetworkManager/system-connections/* 2>/dev/null
  nmcli connection reload 2>/dev/null
  cp -an "$META/apt/sources/." /etc/apt/sources.list.d/ 2>/dev/null
  cp -an "$META/apt/keys/." /etc/apt/trusted.gpg.d/ 2>/dev/null
  cp -an "$META/apt/keyrings-usr/." /usr/share/keyrings/ 2>/dev/null
  mkdir -p /etc/apt/keyrings; cp -an "$META/apt/keyrings-etc/." /etc/apt/keyrings/ 2>/dev/null
  echo "65"; echo "# Esperando a internet..."
  nm-online -q -t 40 2>/dev/null
  echo "70"; echo "# Reinstalando tus apps (Spotify, VS Code, Chrome...). Puede tardar."
  export DEBIAN_FRONTEND=noninteractive
  apt-get update >/dev/null 2>&1
  FALTAN=(); NOHAY=()
  while read -r p; do
    [ -n "$p" ] || continue
    dpkg -s "$p" >/dev/null 2>&1 && continue
    if apt-cache show "$p" >/dev/null 2>&1; then FALTAN+=("$p"); else NOHAY+=("$p"); fi
  done < "$META/paquetes.txt"
  [ ${#FALTAN[@]} -gt 0 ] && apt-get install -y "${FALTAN[@]}" >/dev/null 2>&1
  for p in "${NOHAY[@]}"; do   # apps que se instalaron con un .deb suelto
    case "$p" in
      zoom) curl -fsSL -o /tmp/zoom.deb https://zoom.us/client/latest/zoom_amd64.deb && apt-get install -y /tmp/zoom.deb >/dev/null 2>&1 ;;
      code) curl -fsSL -o /tmp/code.deb "https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64" && apt-get install -y /tmp/code.deb >/dev/null 2>&1 ;;
    esac
  done
  command -v google-chrome >/dev/null && update-alternatives --set x-www-browser /usr/bin/google-chrome-stable 2>/dev/null
  echo "90"; echo "# Últimos retoques..."
  mkdir -p /var/lib/AccountsService/users /var/lib/AccountsService/icons
  cp /usr/share/dartzos/icono-128.png "/var/lib/AccountsService/icons/$USUARIO" 2>/dev/null
  printf '[User]\nIcon=/var/lib/AccountsService/icons/%s\n' "$USUARIO" > "/var/lib/AccountsService/users/$USUARIO"
  rm -rf "$META"
  echo "100"; echo "# ✅ Todo recuperado"
}

case "$MODO" in
  guardar) guardar ;;
  restaurar) restaurar "$@" ;;
  buscar) buscar ;;
  *) echo "Uso: sudo dartz-copia guardar   |   sudo dartz-copia restaurar ARCHIVO" ;;
esac
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-instalar-chrome")"
cat > "/usr/local/sbin/dartz-instalar-chrome" <<'DZ_FIN'
#!/bin/bash
# Descarga Google Chrome de la web oficial de Google y lo pone como navegador por defecto.
# Uso: sudo dartz-instalar-chrome [usuario]
set -e
U="${1:-$SUDO_USER}"
T=$(mktemp -d)
curl -fL --retry 3 -o "$T/chrome.deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt-get install -y "$T/chrome.deb"
rm -rf "$T"
update-alternatives --set x-www-browser /usr/bin/google-chrome-stable 2>/dev/null || true
if [ -n "$U" ] && [ -d "/home/$U" ]; then
  H="/home/$U"
  mkdir -p "$H/.config/xfce4"
  printf 'WebBrowser=google-chrome\n' > "$H/.config/xfce4/helpers.rc"
  printf '[Default Applications]\nx-scheme-handler/http=google-chrome.desktop\nx-scheme-handler/https=google-chrome.desktop\ntext/html=google-chrome.desktop\n' > "$H/.config/mimeapps.list"
  # Chrome tambien en el dock
  mkdir -p "$H/.config/plank/dock1/launchers"
  printf '[PlankDockItemPreferences]\nLauncher=file:///usr/share/applications/google-chrome.desktop\n' \
    > "$H/.config/plank/dock1/launchers/google-chrome.dockitem"
  chown -R "$U:$U" "$H/.config"
fi
echo "Chrome instalado"
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-memoria-auto")"
cat > "/usr/local/sbin/dartz-memoria-auto" <<'DZ_FIN'
#!/bin/bash
# DartzOS: la primera vez que arranca desde un USB, crea la "memoria"
# en el espacio libre del USB, SIEMPRE despues del final de DartzOS,
# para que TODO lo que hagas se guarde ahi. Despues reinicia una vez.
# Solo toca el USB, nunca el disco del ordenador.

blkid -L persistence >/dev/null 2>&1 && exit 0      # ya tiene memoria
grep -qw persistence /proc/cmdline || exit 0

# El USB de DartzOS es el disco entero con la etiqueta "DartzOS"
# (no se usa /run/live/medium porque con "toram" apunta a la copia en RAM)
DISCO=$(lsblk -rpno NAME,TYPE,LABEL | awk '$2=="disk" && $3=="DartzOS"{print $1; exit}')
if [ -z "$DISCO" ]; then
  P=$(blkid -L DartzOS 2>/dev/null)
  [ -n "$P" ] && DISCO="/dev/$(lsblk -no PKNAME "$P" 2>/dev/null | head -1)"
fi
echo "dartz-memoria: USB detectado = $DISCO"
[ -b "$DISCO" ] || exit 0
[ "$(lsblk -dno TRAN "$DISCO" 2>/dev/null)" = "usb" ] || exit 0   # solo USB

# Tamano real de DartzOS (lo dice la propia ISO, sector 16 = descriptor de volumen)
BLOQUES=$(od -An -t u4 -j $((32768+80)) -N 4 "$DISCO" | tr -d ' ')
TAMBLOQ=$(od -An -t u2 -j $((32768+128)) -N 2 "$DISCO" | tr -d ' ')
[ -n "$BLOQUES" ] && [ -n "$TAMBLOQ" ] && [ "$BLOQUES" -gt 0 ] || exit 0
FIN_ISO=$(( (BLOQUES * TAMBLOQ + 511) / 512 ))

# Fin de la ultima particion que ya exista
FIN_PART=$(sfdisk -d "$DISCO" 2>/dev/null | awk -F'[=,]' '/start=/{s=$2+0; z=$4+0; if (s+z>m) m=s+z} END{print m+0}')
INICIO=$(( FIN_ISO > FIN_PART ? FIN_ISO : FIN_PART ))
INICIO=$(( (INICIO / 2048 + 2) * 2048 ))      # margen de seguridad + alineado a 1 MiB

TOTAL=$(blockdev --getsz "$DISCO")
[ $(( TOTAL - INICIO )) -gt 2097152 ] || exit 0   # al menos 1 GB libre

msg(){ plymouth display-message --text="$1" 2>/dev/null; echo "$1"; }
msg "Preparando la memoria de DartzOS en el USB... (solo esta vez)"

echo "${INICIO},,L" | sfdisk --append --force --no-reread "$DISCO" || exit 0
partx -a "$DISCO" 2>/dev/null || partx -u "$DISCO" 2>/dev/null || true
udevadm settle 2>/dev/null; sleep 2
NUEVA=$(lsblk -lnpo NAME,TYPE "$DISCO" | awk '$2=="part"{p=$1} END{print p}')
[ -b "$NUEVA" ] || exit 0
# Comprobacion final: la nueva particion tiene que empezar donde hemos dicho
EMPIEZA=$(cat "/sys/class/block/$(basename "$NUEVA")/start" 2>/dev/null || echo 0)
[ "$EMPIEZA" -ge "$FIN_ISO" ] || { msg "Memoria cancelada por seguridad"; exit 0; }
mkfs.ext4 -q -F -L persistence "$NUEVA" || exit 0
mkdir -p /mnt/dartz-memoria
mount "$NUEVA" /mnt/dartz-memoria || exit 0
echo "/ union" > /mnt/dartz-memoria/persistence.conf
sync; umount /mnt/dartz-memoria

msg "¡Memoria lista! Reiniciando DartzOS... 🐶"
sleep 4
systemctl reboot
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-migrar")"
cat > "/usr/local/sbin/dartz-migrar" <<'DZ_FIN'
#!/bin/bash
# Despues de actualizar DartzOS: pone el aspecto nuevo (dock, barra, terminal, teclado...)
# a los usuarios que ya existian, sin tocar sus archivos. Se ejecuta al arrancar, antes del login.
V=$(cat /etc/dartzos/version 2>/dev/null) || exit 0
for H in /home/*; do
  [ -d "$H" ] || continue
  U=$(basename "$H")
  UID_U=$(id -u "$U" 2>/dev/null) || continue
  [ "$UID_U" -ge 1000 ] || continue
  [ "$(cat "$H/.config/dartzos-version" 2>/dev/null)" = "$V" ] && continue
  echo "dartz-migrar: actualizando el aspecto de $U a DartzOS $V"
  COPIA="$H/.config/dartzos-copia-antes-de-$V"
  mkdir -p "$COPIA"
  X=.config/xfce4/xfconf/xfce-perchannel-xml
  # Apps fijadas en el dock antiguo, para no perderlas
  FIJADAS=$(grep -h '^pinned=' "$H"/.config/xfce4/panel/docklike-*.rc 2>/dev/null | cut -d= -f2- | tr ';' '\n')
  for f in $X/xfce4-panel.xml $X/xsettings.xml $X/xfwm4.xml $X/xfce4-terminal.xml $X/keyboard-layout.xml $X/xfce4-session.xml $X/thunar.xml \
           .config/xfce4/panel .config/gtk-3.0/gtk.css .config/gtk-4.0/gtk.css .icons/default; do
    [ -e "$H/$f" ] && { mkdir -p "$COPIA/$(dirname "$f")"; cp -a "$H/$f" "$COPIA/$f"; }
    [ -e "/etc/skel/$f" ] || continue
    mkdir -p "$H/$(dirname "$f")"
    rm -rf "$H/$f"
    cp -a "/etc/skel/$f" "$H/$f"
  done
  # Dock: se quedan las apps que ya tengas; solo se anaden las nuevas
  if [ ! -d "$H/.config/plank/dock1/launchers" ]; then
    mkdir -p "$H/.config"; cp -a /etc/skel/.config/plank "$H/.config/plank" 2>/dev/null
  fi
  if [ -n "$FIJADAS" ] && [ -d "$H/.config/plank/dock1/launchers" ]; then
    while read -r D; do
      [ -f "$D" ] || continue
      N=$(basename "$D" .desktop)
      [ -f "$H/.config/plank/dock1/launchers/$N.dockitem" ] || \
        printf '[PlankDockItemPreferences]\nLauncher=file://%s\n' "$D" > "$H/.config/plank/dock1/launchers/$N.dockitem"
    done <<< "$FIJADAS"
  fi
  # Atajos de teclado nuevos (⌘C, ⌘V...) en el proximo inicio; el fondo que tenga se queda
  rm -f "$H/.config/dartzos-preparado"
  # Si esta version trae fondo nuevo, se pone una vez; si no, se respeta el que tengas
  if [ "$(cat /etc/dartzos/fondo-version 2>/dev/null)" = "$V" ]; then
    rm -f "$H/.config/dartzos-fondo-puesto"
  else
    touch "$H/.config/dartzos-fondo-puesto"
  fi
  echo "$V" > "$H/.config/dartzos-version"
  chown -R "$U:" "$H/.config" "$H/.icons" 2>/dev/null
done
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-pantalla-login")"
cat > "/usr/local/sbin/dartz-pantalla-login" <<'DZ_FIN'
#!/bin/sh
# Pantalla de inicio de sesión: letra grande en pantallas Retina
L=$(xrandr --query 2>/dev/null | awk '/ connected/ && /[0-9]+mm x [0-9]+mm/ {for(i=1;i<=NF;i++){if($i ~ /^[0-9]+x[0-9]+\+/){split($i,a,"x"); w=a[1]} if($i ~ /mm$/ && !mm){mm=$i}} print w, mm+0; exit}')
PX=${L% *}; MM=${L#* }
if [ -n "$MM" ] && [ "$MM" -gt 0 ] && [ $(( PX * 254 / (MM * 10) )) -gt 170 ]; then
  echo "Xft.dpi: 192" | xrdb -merge
  echo "Xcursor.size: 48" | xrdb -merge
fi
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/local/sbin/dartz-wifi-reset")"
cat > "/usr/local/sbin/dartz-wifi-reset" <<'DZ_FIN'
#!/bin/bash
# DartzOS: bring Wi-Fi back to normal after monitor mode (airmon-ng / aircrack).
# Takes every wireless interface out of monitor mode, restarts the services that
# "airmon-ng check kill" stops, unblocks the radio and reconnects.
# Safe to run anytime. Used by the "Wi-Fi" repair button in the Control Center.

# 1) Stop monitor mode the clean way (renames wlanXmon back to wlanX)
if command -v airmon-ng >/dev/null 2>&1; then
  for i in $(iw dev 2>/dev/null | awk '/Interface/{print $2}'); do
    airmon-ng stop "$i" >/dev/null 2>&1
  done
fi

# 2) Any interface still in monitor mode: force it back to managed (or delete a mon0)
for i in $(iw dev 2>/dev/null | awk '/Interface/{print $2}'); do
  if iw dev "$i" info 2>/dev/null | grep -qi 'type monitor'; then
    ip link set "$i" down 2>/dev/null
    iw dev "$i" set type managed 2>/dev/null || iw dev "$i" del 2>/dev/null
    ip link set "$i" up 2>/dev/null
  fi
done

# 3) Unblock the radio and bring back the services airmon-ng kills
rfkill unblock wifi 2>/dev/null
systemctl unmask wpa_supplicant 2>/dev/null
systemctl start  wpa_supplicant 2>/dev/null
systemctl restart NetworkManager 2>/dev/null

# 4) Make sure Wi-Fi is on and let it reconnect
sleep 2
nmcli radio wifi on 2>/dev/null
exit 0
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-acerca.desktop")"
cat > "/usr/share/applications/dartz-acerca.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=About This Mac
Comment=Model, processor, memory and DartzOS version
Exec=dartz-acerca
Icon=computer
Categories=System;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-ayuda.desktop")"
cat > "/usr/share/applications/dartz-ayuda.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=DartzOS Cool Commands
Comment=List of fun terminal commands
Exec=xfce4-terminal --hold --title=Help -x ayuda
Icon=dartzos
Categories=System;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-cafe.desktop")"
cat > "/usr/share/applications/dartz-cafe.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Awake (don't sleep)
Comment=Keep the computer from sleeping, like caffeinate on macOS
Exec=/usr/local/bin/dartz-cafe
Icon=preferences-desktop-screensaver
Categories=Utility;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-chrome.desktop")"
cat > "/usr/share/applications/dartz-chrome.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Install Google Chrome
Comment=Downloads Google Chrome from Google's website
Exec=xfce4-terminal --hold --title="Install Chrome" -x sudo /usr/local/sbin/dartz-instalar-chrome
Icon=web-browser
Categories=Network;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-color.desktop")"
cat > "/usr/share/applications/dartz-color.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Accent Color
Comment=Pick a color for small interface details
Exec=dartz-color
Icon=preferences-desktop-theme
Categories=Settings;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-control.desktop")"
cat > "/usr/share/applications/dartz-control.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Control Center
Comment=Wi‑Fi, Bluetooth, brightness, volume and music
Exec=dartz-control
Icon=dartz-control
Categories=Settings;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-fondo-diario.desktop")"
cat > "/usr/share/applications/dartz-fondo-diario.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Daily Wallpaper
Comment=A new real photo as your wallpaper every day (turn on/off)
Exec=dartz-fondo-diario
Icon=preferences-desktop-wallpaper
Categories=Settings;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-forrest.desktop")"
cat > "/usr/share/applications/dartz-forrest.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Forrest Running
Comment=Forrest Gump in ASCII from ascii.live
Exec=xfce4-terminal --title=Forrest -x curl ascii.live/forrest
Icon=dartzos
Categories=Utility;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-geforce.desktop")"
cat > "/usr/share/applications/dartz-geforce.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=GeForce NOW
Comment=Play games streamed in the best quality
Exec=geforce-now
Icon=applications-games
Categories=Game;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-instalar.desktop")"
cat > "/usr/share/applications/dartz-instalar.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Install DartzOS
Comment=Installs DartzOS onto this computer's disk
Exec=/usr/local/bin/dartz-instalar
Icon=dartzos
Categories=System;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-pantallas.desktop")"
cat > "/usr/share/applications/dartz-pantallas.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Displays / Pantallas
Comment=Extender o duplicar una segunda pantalla
Exec=dartz-pantallas
Icon=preferences-desktop-display
Categories=Settings;
DZ_FIN
mkdir -p "$(dirname "/usr/share/applications/dartz-scroll.desktop")"
cat > "/usr/share/applications/dartz-scroll.desktop" <<'DZ_FIN'
[Desktop Entry]
Type=Application
Name=Scroll Speed
Comment=Change how fast the trackpad scroll moves
Exec=dartz-scroll
Icon=input-touchpad
Categories=Settings;HardwareSettings;
DZ_FIN
mkdir -p "$(dirname "/usr/share/dartzos/perro.txt")"
cat > "/usr/share/dartzos/perro.txt" <<'DZ_FIN'
$1    /\     ~~~     /\
$1   /  \___________/  \
$1   |    ^       ^    |
$1   |      \(@)/      |
$1 _  \      \_v_/      /  _
$1(o)\ '-.___________.-' /(o)
$1 \  \$2/~~~~~~~~~~~~~~~\$1/  /
$1  \_$2|   .-~~~~~~~-.   |$1_/
$2    |  (           )  |
$2    |  (     .     )  |
$1 _  $2\   '-._____.-'   /$1  _
$1(o)--$2-'-._________.-'-$1--(o)
$2            \_/
DZ_FIN
mkdir -p "$(dirname "/usr/share/dartzos/portatil.svg")"
cat > "/usr/share/dartzos/portatil.svg" <<'DZ_FIN'
<svg xmlns="http://www.w3.org/2000/svg" width="480" height="340" viewBox="0 0 480 340">
  <defs>
    <linearGradient id="pant" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#0a1a3a"/><stop offset="0.6" stop-color="#1d4fa8"/><stop offset="1" stop-color="#5bb4f0"/>
    </linearGradient>
    <linearGradient id="base" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#e9e9ee"/><stop offset="1" stop-color="#9a9aa2"/>
    </linearGradient>
  </defs>
  <!-- tapa -->
  <rect x="78" y="20" width="324" height="226" rx="14" fill="#2b2b30" stroke="#5a5a62" stroke-width="2"/>
  <rect x="92" y="34" width="296" height="198" rx="4" fill="url(#pant)"/>
  <path d="M92 190 C 170 150, 250 230, 388 160 L388 232 L92 232 Z" fill="#ffffff" opacity="0.12"/>
  <circle cx="240" cy="27" r="2" fill="#111"/>
  <!-- base -->
  <path d="M30 252 L450 252 L450 262 C 450 272, 440 278, 425 278 L55 278 C 40 278, 30 272, 30 262 Z" fill="url(#base)"/>
  <rect x="205" y="252" width="70" height="7" rx="3.5" fill="#7b7b83"/>
</svg>
DZ_FIN
mkdir -p "$(dirname "/usr/share/icons/hicolor/scalable/apps/dartz-control.svg")"
cat > "/usr/share/icons/hicolor/scalable/apps/dartz-control.svg" <<'DZ_FIN'
<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">
  <rect x="1" y="2.5" width="14" height="5" rx="2.5" fill="none" stroke="#f5f5f7" stroke-width="1.2"/>
  <circle cx="11.5" cy="5" r="1.6" fill="#f5f5f7"/>
  <rect x="1" y="8.5" width="14" height="5" rx="2.5" fill="#f5f5f7"/>
  <circle cx="4.5" cy="11" r="1.6" fill="#1e1e21"/>
</svg>
DZ_FIN
mkdir -p "$(dirname "/usr/share/plank/themes/DartzOS/dock.theme")"
cat > "/usr/share/plank/themes/DartzOS/dock.theme" <<'DZ_FIN'
# Dock de DartzOS: cristal oscuro con esquinas redondeadas, como en macOS
[PlankTheme]
TopRoundness=16
BottomRoundness=16
LineWidth=1
OuterStrokeColor=255;;255;;255;;70
FillStartColor=58;;58;;64;;140
FillEndColor=44;;44;;50;;150
InnerStrokeColor=255;;255;;255;;25

[PlankDockTheme]
HorizPadding=4
TopPadding=4
BottomPadding=4
ItemPadding=3
IndicatorSize=3
IconShadowSize=1
UrgentBounceHeight=0.6
LaunchBounceHeight=0.4
FadeOpacity=1
ClickTime=300
UrgentBounceTime=600
LaunchBounceTime=600
ActiveTime=300
SlideTime=300
FadeTime=250
HideTime=150
GlowSize=30
GlowTime=10000
GlowPulseTime=2000
UrgentHueShift=150
ItemMoveTime=450
CascadeHide=true
DZ_FIN
mkdir -p "$(dirname "/usr/share/plymouth/themes/dartzos/dartzos.plymouth")"
cat > "/usr/share/plymouth/themes/dartzos/dartzos.plymouth" <<'DZ_FIN'
[Plymouth Theme]
Name=DartzOS
Description=El perrito de DartzOS mientras arranca
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/dartzos
ScriptFile=/usr/share/plymouth/themes/dartzos/dartzos.script
DZ_FIN
mkdir -p "$(dirname "/usr/share/plymouth/themes/dartzos/dartzos.script")"
cat > "/usr/share/plymouth/themes/dartzos/dartzos.script" <<'DZ_FIN'
// Pantalla de arranque de DartzOS: el perrito y una barra de carga

Window.SetBackgroundTopColor(0, 0, 0);
Window.SetBackgroundBottomColor(0, 0, 0);

logo.image = Image("logo.png");
logo.sprite = Sprite(logo.image);
logo.x = Window.GetX() + Window.GetWidth() / 2 - logo.image.GetWidth() / 2;
logo.y = Window.GetY() + Window.GetHeight() / 2 - logo.image.GetHeight() / 2 - 40;
logo.sprite.SetPosition(logo.x, logo.y, 0);

titulo.image = Image.Text("DartzOS", 1, 1, 1);
titulo.sprite = Sprite(titulo.image);
titulo.sprite.SetPosition(Window.GetX() + Window.GetWidth() / 2 - titulo.image.GetWidth() / 2,
                          logo.y + logo.image.GetHeight() + 20, 1);

barra.image = Image("barra.png");
barra.sprite = Sprite();
barra.x = Window.GetX() + Window.GetWidth() / 2 - 120;
barra.y = logo.y + logo.image.GetHeight() + 60;

fun progreso(duracion, avance) {
  ancho = Math.Int(240 * avance);
  if (ancho < 1) ancho = 1;
  barra.sprite.SetImage(barra.image.Scale(ancho, 6));
  barra.sprite.SetPosition(barra.x, barra.y, 1);
}
Plymouth.SetBootProgressFunction(progreso);
DZ_FIN
mkdir -p "$(dirname "/etc/skel/.config/fastfetch/config.jsonc")"
cat > "/etc/skel/.config/fastfetch/config.jsonc" <<'DZ_FIN'
{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {
    "type": "file",
    "source": "/usr/share/dartzos/perro.txt",
    "color": { "1": "yellow", "2": "blue", "3": "magenta" },
    "padding": { "right": 3 }
  },
  "display": { "separator": "  " },
  "modules": [
    "title",
    "separator",
    { "type": "os", "key": "Sistema   " },
    { "type": "kernel", "key": "Kernel    " },
    { "type": "uptime", "key": "Encendido " },
    { "type": "host", "key": "Ordenador " },
    { "type": "cpu", "key": "Procesador" },
    { "type": "gpu", "key": "Gráficos  " },
    { "type": "memory", "key": "Memoria   " },
    { "type": "disk", "key": "Disco     " },
    { "type": "localip", "key": "Red       " },
    { "type": "battery", "key": "Batería   " },
    "break",
    "colors"
  ]
}
DZ_FIN
mkdir -p "$(dirname "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml")"
cat > "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml" <<'DZ_FIN'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="thunar" version="1.0">
  <property name="last-view" type="string" value="ThunarIconView"/>
  <property name="last-icon-view-zoom-level" type="string" value="THUNAR_ZOOM_LEVEL_100_PERCENT"/>
  <property name="last-side-pane" type="string" value="ThunarShortcutsPane"/>
  <property name="last-location-bar" type="string" value="ThunarLocationButtons"/>
  <property name="misc-symbolic-icons-in-sidepane" type="bool" value="true"/>
  <property name="misc-small-toolbar-icons" type="bool" value="true"/>
  <property name="last-show-hidden" type="bool" value="false"/>
</channel>
DZ_FIN
mkdir -p "$(dirname "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml")"
cat > "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml" <<'DZ_FIN'
<?xml version="1.0" encoding="UTF-8"?>
<!-- No mostrar en el escritorio los discos del ordenador (macOS, Windows...) -->
<channel name="xfce4-desktop" version="1.0">
  <property name="desktop-icons" type="empty">
    <property name="file-icons" type="empty">
      <property name="show-removable" type="bool" value="false"/>
      <property name="show-filesystem" type="bool" value="false"/>
    </property>
  </property>
</channel>
DZ_FIN
mkdir -p "$(dirname "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml")"
cat > "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml" <<'DZ_FIN'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-power-manager" version="1.0">
  <property name="xfce4-power-manager" type="empty">
    <property name="logind-handle-lid-switch" type="bool" value="true"/>
    <property name="lock-screen-suspend-hibernate" type="bool" value="true"/>
    <property name="lid-action-on-battery" type="uint" value="1"/>
    <property name="lid-action-on-ac" type="uint" value="1"/>
    <property name="inactivity-sleep-mode-on-battery" type="uint" value="1"/>
    <property name="inactivity-on-battery" type="uint" value="20"/>
    <property name="show-tray-icon" type="bool" value="false"/>
  </property>
</channel>
DZ_FIN
mkdir -p "$(dirname "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-session.xml")"
cat > "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-session.xml" <<'DZ_FIN'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-session" version="1.0">
  <property name="compat" type="empty">
    <!-- Arranca el llavero (gnome-keyring): guarda las contraseñas del wifi y de las apps -->
    <property name="LaunchGNOME" type="bool" value="true"/>
  </property>
  <property name="general" type="empty">
    <property name="SaveOnExit" type="bool" value="false"/>
  </property>
</channel>
DZ_FIN
mkdir -p "$(dirname "/usr/share/dartzos/logo.svg")"
cat > "/usr/share/dartzos/logo.svg" <<'DZ_FIN'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <defs>
    <radialGradient id="belly" cx="50%" cy="45%" r="60%">
      <stop offset="0%" stop-color="#FFF1DC"/>
      <stop offset="100%" stop-color="#EBC796"/>
    </radialGradient>
    <linearGradient id="steel" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="#3B4757"/>
      <stop offset="50%" stop-color="#5D6E84"/>
      <stop offset="100%" stop-color="#3B4757"/>
    </linearGradient>
    <radialGradient id="gold" cx="50%" cy="40%" r="65%">
      <stop offset="0%" stop-color="#E0A45A"/>
      <stop offset="100%" stop-color="#B9772F"/>
    </radialGradient>
  </defs>

  <g stroke="#1C1B22" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
    <!-- tail (short fluffy yorkie tail) -->
    <path d="M256 424 c-22 4 -30 30 -18 46 l6 -10 6 14 8 -12 8 12 6 -14 6 10 c12 -16 4 -42 -22 -46 Z" fill="#4E5D71"/>
    <!-- back legs: raised up toward the viewer, pads showing -->
    <g transform="rotate(-28 160 400)">
      <rect x="128" y="352" width="64" height="98" rx="32" fill="url(#gold)"/>
    </g>
    <g transform="rotate(28 352 400)">
      <rect x="320" y="352" width="64" height="98" rx="32" fill="url(#gold)"/>
    </g>

    <!-- shaggy long-haired body (steel blue fur) -->
    <path fill="url(#steel)" d="
      M256 150
      C330 150 372 200 378 262
      l14 10 -12 8 16 14 -16 6 14 16 -18 4 10 18 -20 0
      C352 404 306 440 256 440
      C206 440 160 404 152 338
      l-20 0 10 -18 -18 -4 14 -16 -16 -6 16 -14 -12 -8 14 -10
      C140 200 182 150 256 150 Z"/>

    <!-- belly -->
    <ellipse cx="256" cy="318" rx="74" ry="98" fill="url(#belly)" stroke-width="5"/>
    <!-- belly button & fur tufts -->
    <path d="M250 340 q6 6 12 0" fill="none" stroke-width="4"/>
    <path d="M236 262 q8 -8 14 0 M262 262 q8 -8 14 0" fill="none" stroke="#C9A06B" stroke-width="4"/>

    <!-- front paws: bent up beside the head, pads toward viewer -->
    <g transform="rotate(38 168 214)">
      <rect x="136" y="180" width="60" height="92" rx="30" fill="url(#gold)"/>
    </g>
    <g transform="rotate(-38 344 214)">
      <rect x="316" y="180" width="60" height="92" rx="30" fill="url(#gold)"/>
    </g>

    <!-- ears -->
    <path d="M190 112 L176 22 L240 76 Z" fill="url(#gold)"/>
    <path d="M322 112 L336 22 L272 76 Z" fill="url(#gold)"/>
    <path d="M196 96 L188 48 L224 80 Z" fill="#F2B8A8" stroke="none"/>
    <path d="M316 96 L324 48 L288 80 Z" fill="#F2B8A8" stroke="none"/>

    <!-- head -->
    <path fill="url(#gold)" d="
      M256 48
      C318 48 352 92 350 140
      l12 10 -14 6 8 14 -16 2
      C330 210 296 230 256 230
      C216 230 182 210 172 172
      l-16 -2 8 -14 -14 -6 12 -10
      C160 92 194 48 256 48 Z"/>

    <!-- muzzle -->
    <ellipse cx="256" cy="172" rx="50" ry="38" fill="#F7DDB6" stroke-width="5"/>

    <!-- happy closed eyes -->
    <path d="M206 128 q14 -16 28 0" fill="none" stroke-width="8"/>
    <path d="M278 128 q14 -16 28 0" fill="none" stroke-width="8"/>

    <!-- nose -->
    <path d="M238 152 q18 -10 36 0 q-4 18 -18 20 q-14 -2 -18 -20 Z" fill="#1C1B22"/>
    <!-- mouth -->
    <path d="M256 172 v10 M256 182 q-14 14 -26 2 M256 182 q14 14 26 2" fill="none" stroke-width="5"/>
    <!-- tongue -->
    <path d="M246 188 q10 30 20 0 Z" fill="#E9667A" stroke-width="5"/>

    <!-- mechon de pelo en la cabeza (sin lazo) -->
    <path d="M232 62 q10 -26 24 -6 q12 -24 26 4 q-10 10 -26 10 q-14 0 -24 -8 Z" fill="url(#gold)"/>
  </g>

  <!-- paw pads (no outline) -->
  <g fill="#3A2C2C">
    <!-- front left -->
    <g transform="translate(150 238) rotate(38)">
      <ellipse cx="0" cy="8" rx="13" ry="10"/>
      <circle cx="-14" cy="-10" r="5.5"/><circle cx="-4" cy="-16" r="5.5"/>
      <circle cx="6" cy="-16" r="5.5"/><circle cx="15" cy="-9" r="5.5"/>
    </g>
    <!-- front right -->
    <g transform="translate(362 238) rotate(-38)">
      <ellipse cx="0" cy="8" rx="13" ry="10"/>
      <circle cx="-15" cy="-9" r="5.5"/><circle cx="-6" cy="-16" r="5.5"/>
      <circle cx="4" cy="-16" r="5.5"/><circle cx="14" cy="-10" r="5.5"/>
    </g>
    <!-- back left -->
    <g transform="translate(148 384) rotate(-28)">
      <ellipse cx="0" cy="10" rx="15" ry="11"/>
      <circle cx="-16" cy="-9" r="6"/><circle cx="-5" cy="-16" r="6"/>
      <circle cx="6" cy="-16" r="6"/><circle cx="17" cy="-9" r="6"/>
    </g>
    <!-- back right -->
    <g transform="translate(364 384) rotate(28)">
      <ellipse cx="0" cy="10" rx="15" ry="11"/>
      <circle cx="-17" cy="-9" r="6"/><circle cx="-6" cy="-16" r="6"/>
      <circle cx="5" cy="-16" r="6"/><circle cx="16" cy="-9" r="6"/>
    </g>
  </g>
</svg>
DZ_FIN
mkdir -p "$(dirname "/usr/share/dartzos/noche.svg")"
cat > "/usr/share/dartzos/noche.svg" <<'DZ_FIN'
<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1600" viewBox="0 0 2560 1600">
  <!-- DartzOS "Noche": cintas de luz sobre negro, formando una D -->
  <defs>
    <radialGradient id="cielo" cx="0.62" cy="0.38" r="0.9">
      <stop offset="0" stop-color="#1a1b22"/>
      <stop offset="0.55" stop-color="#08080b"/>
      <stop offset="1" stop-color="#000000"/>
    </radialGradient>
    <filter id="brillo" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="38"/></filter>
    <filter id="brillo2" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="9"/></filter>
    <linearGradient id="luz" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#8f96ad"/>
      <stop offset="0.5" stop-color="#e8ecf6"/>
      <stop offset="1" stop-color="#5d6478"/>
    </linearGradient>
    <linearGradient id="luzazul" x1="0" y1="1" x2="1" y2="0">
      <stop offset="0" stop-color="#2a4a8a"/>
      <stop offset="0.6" stop-color="#9cc4ff"/>
      <stop offset="1" stop-color="#3b5ea8"/>
    </linearGradient>
    <!-- La D: barra vertical + curva -->
    <path id="d1" d="M1500 -120 L1500 1720"/>
    <path id="d2" d="M1500 220 L1880 220 A580 580 0 0 1 1880 1380 L1500 1380"/>
    <!-- Cintas que cruzan desde la izquierda -->
    <path id="c1" d="M-200 1250 C 300 1250, 450 900, 800 900 S 1200 1250, 1500 1250"/>
    <path id="c2" d="M-200 560 C 250 560, 520 330, 900 330 S 1300 560, 1500 560"/>
  </defs>
  <rect width="2560" height="1600" fill="url(#cielo)"/>
  <g fill="none" stroke-linecap="round" stroke-linejoin="round">
    <!-- brillos (debajo) -->
    <g stroke="url(#luz)" stroke-width="250" filter="url(#brillo)" opacity="0.85">
      <use href="#c1"/><use href="#c2"/>
    </g>
    <g stroke="url(#luzazul)" stroke-width="260" filter="url(#brillo)" opacity="0.9">
      <use href="#d1"/><use href="#d2"/>
    </g>
    <g stroke="#dfe5f2" stroke-width="196" filter="url(#brillo2)" opacity="0.55">
      <use href="#c1"/><use href="#c2"/><use href="#d1"/><use href="#d2"/>
    </g>
    <!-- cuerpo oscuro de las cintas -->
    <g stroke="#040406" stroke-width="180">
      <use href="#c1"/><use href="#c2"/><use href="#d1"/><use href="#d2"/>
    </g>
    <!-- filo fino de luz -->
    <g stroke="#ffffff" stroke-opacity="0.10" stroke-width="182">
      <use href="#c1"/><use href="#c2"/><use href="#d1"/><use href="#d2"/>
    </g>
    <g stroke="#040406" stroke-width="176">
      <use href="#c1"/><use href="#c2"/><use href="#d1"/><use href="#d2"/>
    </g>
  </g>
</svg>
DZ_FIN
mkdir -p /usr/share/backgrounds/dartzos
apt-get install -y --no-upgrade librsvg2-bin >/dev/null 2>&1 || true
rsvg-convert /usr/share/dartzos/noche.svg -o /usr/share/backgrounds/dartzos/noche.jpg 2>/dev/null || true  # (PNG por dentro; se ve igual)
echo "   (instalando yt-dlp para el buscador de shorts, puede tardar)"; pip3 install --break-system-packages -U "yt-dlp[default]" imageio-ffmpeg deno >/dev/null 2>&1 || true
mkdir -p "$(dirname "/tmp/dartz-hook.sh")"
cat > "/tmp/dartz-hook.sh" <<'DZ_FIN'
#!/bin/sh
# Últimos retoques de DartzOS (se ejecuta dentro del sistema mientras se construye,
# y tambien al actualizar un USB que ya funciona: DARTZ_EN_VIVO=1)
[ -n "${DARTZ_EN_VIVO:-}" ] || set -e

echo ">>> Poniendo nombre: DartzOS"
rm -f /etc/os-release
cat > /etc/os-release <<'EOF'
PRETTY_NAME="DartzOS 2.0 (Huella)"
NAME="DartzOS"
VERSION_ID="2.0"
VERSION="2.0 (Huella)"
VERSION_CODENAME=trixie
ID=debian
HOME_URL="https://www.debian.org/"
EOF
printf 'DartzOS 2.0 (Huella) \\n \\l\n\n' > /etc/issue
echo "DartzOS 2.0 (Huella)" > /etc/issue.net

echo ">>> Icono del perrito"
mkdir -p /usr/share/icons/hicolor/128x128/apps /usr/share/icons/hicolor/scalable/apps
cp /usr/share/dartzos/icono-128.png /usr/share/icons/hicolor/128x128/apps/dartzos.png || true
cp /usr/share/dartzos/logo.svg /usr/share/icons/hicolor/scalable/apps/dartzos.svg || true
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

echo ">>> Fondo de pantalla"
mkdir -p /usr/share/backgrounds/dartzos
cp /usr/share/dartzos/fondo.png /usr/share/backgrounds/dartzos/fondo.png || true

echo ">>> Pantalla de arranque (plymouth)"
plymouth-set-default-theme dartzos || true
[ -n "${DARTZ_EN_VIVO:-}" ] || update-initramfs -u -k all

echo ">>> Panel tipo macOS: barra de arriba + dock abajo"
XML=/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p "$XML" /etc/skel/.config/xfce4/panel
apt-get install -y plank dconf-cli >/dev/null 2>&1 || true
apt-get install -y xfce4-docklike-plugin xfce4-xkb-plugin >/dev/null 2>&1 || true
if command -v plank >/dev/null 2>&1; then DOCK=plank
elif ls /usr/lib/*/xfce4/panel/plugins/libdocklike* >/dev/null 2>&1; then DOCK=docklike
else DOCK=tasklist; fi
if ls /usr/lib/*/xfce4/panel/plugins/libxkb* >/dev/null 2>&1; then XKB=xkb; else XKB=separator; fi
echo "    dock=$DOCK teclado=$XKB"
if [ "$DOCK" = plank ]; then
  PANELES='<value type="int" value="1"/>'
else
  PANELES='<value type="int" value="1"/><value type="int" value="2"/>'
fi
cat > "$XML/xfce4-panel.xml" <<EOX
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    $PANELES
    <property name="dark-mode" type="bool" value="true"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=6;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="size" type="uint" value="26"/>
      <property name="icon-size" type="uint" value="16"/>
      <property name="enable-struts" type="bool" value="true"/>
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.05"/><value type="double" value="0.05"/><value type="double" value="0.06"/><value type="double" value="0.40"/>
      </property>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/><value type="int" value="2"/><value type="int" value="3"/><value type="int" value="8"/><value type="int" value="4"/><value type="int" value="5"/><value type="int" value="6"/><value type="int" value="9"/><value type="int" value="7"/>
      </property>
    </property>
    <property name="panel-2" type="empty">
      <property name="position" type="string" value="p=10;x=0;y=0"/>
      <property name="length" type="uint" value="1"/>
      <property name="length-adjust" type="bool" value="true"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="size" type="uint" value="56"/>
      <property name="autohide-behavior" type="uint" value="1"/>
      <property name="icon-size" type="uint" value="44"/>
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.165"/><value type="double" value="0.165"/><value type="double" value="0.173"/><value type="double" value="0.80"/>
      </property>
      <property name="plugin-ids" type="array">
        <value type="int" value="20"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu"/>
    <property name="plugin-2" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-3" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
    </property>
    <property name="plugin-4" type="string" value="pulseaudio"/>
    <property name="plugin-5" type="string" value="power-manager-plugin"/>
    <property name="plugin-6" type="string" value="notification-plugin"/>
    <property name="plugin-9" type="string" value="launcher">
      <property name="items" type="array">
        <value type="string" value="dartz-control.desktop"/>
      </property>
      <property name="show-label" type="bool" value="false"/>
      <property name="disable-tooltips" type="bool" value="true"/>
    </property>
    <property name="plugin-7" type="string" value="clock">
      <property name="mode" type="uint" value="2"/>
      <property name="digital-layout" type="uint" value="3"/>
      <property name="digital-time-format" type="string" value="%a %-d %b  %H:%M"/>
      <property name="digital-time-font" type="string" value="Inter Medium 10"/>
    </property>
    <property name="plugin-8" type="string" value="$XKB">
      <property name="display-type" type="uint" value="2"/>
      <property name="display-name" type="uint" value="0"/>
      <property name="group-policy" type="uint" value="0"/>
    </property>
    <property name="plugin-20" type="string" value="$DOCK">
      <property name="show-labels" type="bool" value="false"/>
      <property name="flat-buttons" type="bool" value="true"/>
      <property name="show-handle" type="bool" value="false"/>
    </property>
  </property>
</channel>
EOX
mkdir -p /etc/skel/.config/xfce4/panel/launcher-9
cp /usr/share/applications/dartz-control.desktop /etc/skel/.config/xfce4/panel/launcher-9/dartz-control.desktop 2>/dev/null || true
cat > /etc/skel/.config/xfce4/panel/whiskermenu-1.rc <<'EOX'
button-icon=dartzos
button-title=
show-button-title=false
show-button-icon=true
launcher-show-name=true
launcher-show-description=false
position-categories-alternate=true
menu-width=520
menu-height=560
favorites=dartz-acerca.desktop,dartz-control.desktop,google-chrome.desktop,firefox-esr.desktop,thunar.desktop,xfce4-terminal.desktop,dartz-cafe.desktop,dartz-ayuda.desktop,dartz-forrest.desktop,xfce4-settings-manager.desktop
EOX
cat > /etc/skel/.config/xfce4/panel/docklike-20.rc <<'EOX'
[user]
pinned=/usr/share/applications/thunar.desktop;/usr/share/applications/google-chrome.desktop;/usr/share/applications/firefox-esr.desktop;/usr/share/applications/xfce4-terminal.desktop;/usr/share/applications/mousepad.desktop;/usr/share/applications/xfce4-settings-manager.desktop;/usr/share/applications/dartz-ayuda.desktop;
indicatorStyle=2
indicatorOrientation=0
EOX

if [ "$DOCK" = plank ]; then
  echo "    Dock redondeado (Plank): se esconde solo en pantalla completa"
  mkdir -p /etc/skel/.config/plank/dock1/launchers /etc/dconf/profile /etc/dconf/db/local.d
  ITEMS=""
  for app in thunar google-chrome firefox-esr xfce4-terminal mousepad ristretto xfce4-settings-manager dartz-ayuda; do
    printf '[PlankDockItemPreferences]\nLauncher=file:///usr/share/applications/%s.desktop\n' "$app" \
      > /etc/skel/.config/plank/dock1/launchers/$app.dockitem
    ITEMS="$ITEMS'$app.dockitem',"
  done
  printf 'user-db:user\nsystem-db:local\n' > /etc/dconf/profile/user
  cat > /etc/dconf/db/local.d/10-dartzos-dock <<EOD
[net/launchpad/plank/docks/dock1]
theme='DartzOS'
hide-mode='intelligent'
position='bottom'
alignment='center'
icon-size=48
zoom-enabled=true
zoom-percent=125
show-dock-item=false
pressure-reveal=false
dock-items=[${ITEMS%,}]
EOD
  dconf update || true
  cat > /etc/xdg/autostart/plank.desktop <<'EOD'
[Desktop Entry]
Type=Application
Name=Dock
Exec=sh -c "sleep 1; plank"
OnlyShowIn=XFCE;
NoDisplay=true
EOD
fi

echo ">>> Aspecto tipo macOS: tema WhiteSur, iconos, cursor y letra Inter"
TEMA=Greybird-dark; ICONOS=elementary-xfce-dark; CURSOR=Adwaita; VENTANAS=Default-xhdpi
T=/tmp/whitesur; rm -rf $T; mkdir -p $T
for intento in 1 2 3; do
  git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git $T/gtk && break
  echo "    (reintentando descarga de WhiteSur-gtk...)"; rm -rf $T/gtk; sleep 5
done
if [ -x $T/gtk/install.sh ]; then
  (cd $T/gtk && HOME=/root USER=root LOGNAME=root SUDO_USER= TERM=xterm-256color COLUMNS=120 \
     bash ./install.sh -d /usr/share/themes -c dark </dev/null; echo "    install.sh termino con codigo $?") 2>&1 | tail -40 || true
  if ! ls /usr/share/themes | grep -qi whitesur; then
    echo "    Probando los temas ya hechos (carpeta release) de WhiteSur"
    for f in $T/gtk/release/*.tar.xz; do [ -f "$f" ] && tar -xf "$f" -C /usr/share/themes || true; done
  fi
  ls /usr/share/themes | grep -i whitesur || echo "    WhiteSur-gtk NO se instalo"
fi
if git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git $T/icons >/dev/null 2>&1; then
  (cd $T/icons && ./install.sh -d /usr/share/icons -t default) || true
fi
if git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git $T/cursors >/dev/null 2>&1; then
  [ -d $T/cursors/dist ] && cp -r $T/cursors/dist /usr/share/icons/WhiteSur-cursors || true
fi
rm -rf $T
for v in WhiteSur-Dark WhiteSur-Dark-blue WhiteSur-Dark-solid $(ls /usr/share/themes | grep -i '^whitesur.*dark' | grep -vi hdpi); do
  [ -f /usr/share/themes/$v/gtk-3.0/gtk.css ] && { TEMA=$v; break; }
done
if [ "$TEMA" = Greybird-dark ]; then
  echo "    Plan B: tema Arc-Dark de Debian"
  apt-get install -y arc-theme >/dev/null 2>&1 || true
  [ -d /usr/share/themes/Arc-Dark ] && TEMA=Arc-Dark
fi
for v in WhiteSur-Dark-xhdpi WhiteSur-Dark-hdpi WhiteSur-Dark; do
  [ -d /usr/share/themes/$v/xfwm4 ] && { VENTANAS=$v; break; }
done
[ -d /usr/share/icons/WhiteSur-dark ] && ICONOS=WhiteSur-dark
[ -d /usr/share/icons/WhiteSur-cursors ] && CURSOR=WhiteSur-cursors
apt-get install -y fonts-jetbrains-mono >/dev/null 2>&1 || true
if fc-list 2>/dev/null | grep -qi "JetBrains Mono"; then MONO="JetBrains Mono 11"; else MONO="DejaVu Sans Mono 11"; fi
echo "    letra terminal=$MONO"
echo "    tema=$TEMA ventanas=$VENTANAS iconos=$ICONOS cursor=$CURSOR"
gtk-update-icon-cache -f /usr/share/icons/$ICONOS 2>/dev/null || true

cat > "$XML/xsettings.xml" <<EOX
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="$TEMA"/>
    <property name="IconThemeName" type="string" value="$ICONOS"/>
  </property>
  <property name="Gdk" type="empty">
    <property name="WindowScalingFactor" type="int" value="2"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="CursorThemeName" type="string" value="$CURSOR"/>
    <property name="CursorThemeSize" type="int" value="48"/>
    <property name="FontName" type="string" value="Inter 10"/>
    <property name="MonospaceFontName" type="string" value="$MONO"/>
  </property>
  <property name="Xft" type="empty">
    <property name="Antialias" type="int" value="1"/>
    <property name="HintStyle" type="string" value="hintslight"/>
    <property name="RGBA" type="string" value="rgb"/>
  </property>
</channel>
EOX
cat > "$XML/xfwm4.xml" <<EOX
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="$VENTANAS"/>
    <property name="button_layout" type="string" value="CHM|"/>
    <property name="title_alignment" type="string" value="center"/>
    <property name="title_font" type="string" value="Inter Semi-Bold 10"/>
    <property name="use_compositing" type="bool" value="true"/>
    <property name="show_dock_shadow" type="bool" value="true"/>
    <property name="frame_opacity" type="int" value="100"/>
    <property name="tile_on_move" type="bool" value="true"/>
    <property name="show_dock_shadow" type="bool" value="false"/>
    <property name="snap_to_border" type="bool" value="true"/>
    <property name="snap_to_windows" type="bool" value="true"/>
    <property name="wrap_windows" type="bool" value="false"/>
    <property name="wrap_workspaces" type="bool" value="false"/>
  </property>
</channel>
EOX
mkdir -p /etc/skel/.icons/default
printf '[Icon Theme]\nInherits=%s\n' "$CURSOR" > /etc/skel/.icons/default/index.theme

echo ">>> Pantalla de inicio de sesion (con tu usuario y contrasena)"
cat > /etc/lightdm/lightdm-gtk-greeter.conf <<EOX
[greeter]
background=/usr/share/backgrounds/dartzos/noche.jpg
user-background=false
theme-name=$TEMA
icon-theme-name=$ICONOS
cursor-theme-name=$CURSOR
font-name=Inter 11
xft-antialias=true
xft-hintstyle=hintslight
indicators=~host;~spacer;~clock;~spacer;~session;~power
clock-format=%a %-d %b  %H:%M
default-user-image=/usr/share/dartzos/icono-128.png
hide-user-image=false
EOX

echo ">>> Estilo Apple: un solo color de accion (azul), terminal y fuentes"
mkdir -p /etc/skel/.config/gtk-3.0 /etc/skel/.config/gtk-4.0
cat > /etc/skel/.config/gtk-3.0/gtk.css <<'EOX'
/* DartzOS: un unico color de accion, el azul (#0071e3), como en el diseno de Apple */
@define-color theme_selected_bg_color #0071e3;
@define-color selected_bg_color #0071e3;
@define-color accent_color #2997ff;
@define-color accent_bg_color #0071e3;
@define-color theme_selected_fg_color #ffffff;
EOX
cp /etc/skel/.config/gtk-3.0/gtk.css /etc/skel/.config/gtk-4.0/gtk.css
cat > "$XML/xfce4-terminal.xml" <<'EOX'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-terminal" version="1.0">
  <property name="font-name" type="string" value="@MONO@"/>
  <property name="font-use-system" type="bool" value="false"/>
  <property name="color-use-theme" type="bool" value="false"/>
  <property name="color-background" type="string" value="#1e1e22"/>
  <property name="color-foreground" type="string" value="#f5f5f7"/>
  <property name="color-cursor" type="string" value="#2997ff"/>
  <property name="color-cursor-use-default" type="bool" value="false"/>
  <property name="color-selection" type="string" value="#0071e3"/>
  <property name="color-selection-use-default" type="bool" value="false"/>
  <property name="color-palette" type="string" value="#1e1e22;#ff5f57;#28c840;#febc2e;#2997ff;#bf5af2;#64d2ff;#e5e5ea;#636366;#ff6961;#32d74b;#ffd60a;#409cff;#da8fff;#70d7ff;#ffffff"/>
  <property name="color-bold-is-bright" type="bool" value="true"/>
  <property name="background-mode" type="string" value="TERMINAL_BACKGROUND_TRANSPARENT"/>
  <property name="background-darkness" type="double" value="0.92"/>
  <property name="misc-cursor-shape" type="string" value="TERMINAL_CURSOR_SHAPE_IBEAM"/>
  <property name="misc-cursor-blinks" type="bool" value="true"/>
  <property name="misc-menubar-default" type="bool" value="false"/>
  <property name="misc-toolbar-default" type="bool" value="false"/>
  <property name="misc-borders-default" type="bool" value="true"/>
  <property name="misc-default-geometry" type="string" value="96x28"/>
  <property name="misc-tab-close-middle-click" type="bool" value="true"/>
  <property name="scrolling-bar" type="string" value="TERMINAL_SCROLLBAR_NONE"/>
  <property name="scrolling-unlimited" type="bool" value="true"/>
  <property name="title-mode" type="string" value="TERMINAL_TITLE_REPLACE"/>
</channel>
EOX
sed -i "s/@MONO@/$MONO/" "$XML/xfce4-terminal.xml"
cat >> /etc/skel/.config/gtk-3.0/gtk.css <<'EOX'

/* Archivos (Thunar) como el Finder: barra lateral oscura con seleccion en pastilla */
.thunar placessidebar, .thunar .sidebar, placessidebar { background-color: #28282c; }
placessidebar row { border-radius: 7px; margin: 1px 8px; padding: 3px 6px; }
placessidebar row:selected, placessidebar row:selected:focus { background-color: rgba(255,255,255,0.13); color: #ffffff; }
placessidebar row image { color: #0a84ff; }
.thunar toolbar, .thunar .toolbar { background-color: #232326; border: none; padding: 4px 8px; }
.thunar .view, .thunar iconview { background-color: #1e1e21; }
.thunar iconview:selected { background-color: rgba(10,132,255,0.35); border-radius: 8px; }

/* Terminal: un poco de margen alrededor del texto, como en el Mac */
vte-terminal, VteTerminal { padding: 8px 12px; }
/* Esquinas redondeadas en menus y ventanitas */
menu, .menu, .context-menu, popover, tooltip { border-radius: 10px; }
EOX

echo ">>> Teclado espanol de Mac (y ingles para cambiar)"
cat > /etc/default/keyboard <<'EOX'
XKBMODEL="pc105"
XKBLAYOUT="es"
XKBVARIANT="mac"
XKBOPTIONS=""
BACKSPACE="guess"
EOX
cat > "$XML/keyboard-layout.xml" <<'EOX'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="keyboard-layout" version="1.0">
  <property name="Default" type="empty">
    <property name="XkbDisable" type="bool" value="false"/>
    <property name="XkbModel" type="string" value="pc105"/>
    <property name="XkbLayout" type="string" value="es,us,ua,ru,fr,de,it,pt"/>
    <property name="XkbVariant" type="string" value="mac,,,,,,,"/>
    <property name="XkbOptions" type="empty">
      <property name="Group" type="string" value="grp:ctrl_space_toggle"/>
    </property>
  </property>
</channel>
EOX
systemctl enable dartz-teclado.service 2>/dev/null || true

echo ">>> Fondos con fotos reales (libres, CC0)"
apt-get install -y budgie-backgrounds >/dev/null 2>&1 || echo "    (no hay budgie-backgrounds)"
for d in /usr/share/backgrounds/budgie /usr/share/backgrounds/budgie-backgrounds; do
  [ -d "$d" ] || continue
  for f in "$d"/*.jpg "$d"/*.png "$d"/*.jpeg; do
    [ -f "$f" ] && ln -sf "$f" "/usr/share/backgrounds/dartzos/foto-$(basename "$f")"
  done
done
echo "    fotos: $(ls /usr/share/backgrounds/dartzos | grep -c '^foto-' || true)"

echo ">>> Fondo por defecto (para cualquier pantalla nueva): DartzOS Noche"
mkdir -p /usr/share/images/desktop-base
ln -sf /usr/share/backgrounds/dartzos/noche.jpg /usr/share/images/desktop-base/default 2>/dev/null || true
systemctl enable systemd-timesyncd 2>/dev/null || true
echo ">>> Memoria comprimida (zram): va mas fluido con poca RAM"
if apt-get install -y zram-tools >/dev/null 2>&1; then
  printf 'ALGO=zstd\nPERCENT=50\nPRIORITY=100\n' > /etc/default/zramswap
  systemctl enable zramswap 2>/dev/null || true
fi
echo ">>> Bateria: TLP (ahorro de energia para portatiles)"
apt-get install -y tlp >/dev/null 2>&1 && systemctl enable tlp 2>/dev/null || echo "    (sin TLP)"

echo ">>> Menos escrituras en el USB (para que vaya mas rapido)"
systemctl mask apt-daily.timer apt-daily-upgrade.timer man-db.timer e2scrub_all.timer 2>/dev/null || true
# Arranque mas rapido: nada de esperar a la red ni servicios que no se usan
systemctl mask NetworkManager-wait-online.service systemd-networkd-wait-online.service 2>/dev/null || true
systemctl disable ModemManager.service 2>/dev/null || true
systemctl mask ModemManager.service 2>/dev/null || true

echo ">>> Instalador de DartzOS (Calamares)"
B=$(ls -d /etc/calamares/branding/* 2>/dev/null | head -1)
if [ -n "$B" ] && [ -f "$B/branding.desc" ]; then
  sed -i -E 's/^(\s*)(productName|shortProductName|versionedName|shortVersionedName|bootloaderEntryName):.*/\1\2: DartzOS/' "$B/branding.desc" || true
  cp /usr/share/dartzos/icono-128.png "$B/dartzos-logo.png" 2>/dev/null && \
    sed -i -E 's/^(\s*)(productLogo|productIcon):.*/\1\2: "dartzos-logo.png"/' "$B/branding.desc" || true
fi
U=/etc/calamares/modules/unpackfs.conf
[ -f "$U" ] && sed -i -E 's#source: *"?[^"]*filesystem\.squashfs"?#source: "/run/dartzos/filesystem.squashfs"#' "$U" || true
rm -f /usr/share/applications/install-debian.desktop /etc/skel/Desktop/install-debian.desktop 2>/dev/null || true
# Quitar el icono automatico "Install Debian" del escritorio
grep -l -i -E "calamares|install-debian" /etc/xdg/autostart/*.desktop 2>/dev/null | xargs -r rm -f
rm -f /usr/bin/add-calamares-desktop-icon 2>/dev/null || true

echo ">>> Terminal: colores, comandos chulos y bienvenida"
grep -q "/etc/dartzos/bashrc" /etc/skel/.bashrc 2>/dev/null || cat >> /etc/skel/.bashrc <<'EOF'

# ----- DartzOS -----
[ -f /etc/dartzos/bashrc ] && . /etc/dartzos/bashrc
EOF

echo ">>> Ventiladores del MacBook"
systemctl enable mbpfan 2>/dev/null || true

echo ">>> Permisos y memoria automática del USB"
chmod +x /usr/local/bin/* /usr/local/sbin/* 2>/dev/null || true
systemctl enable dartz-memoria.service
systemctl enable dartz-migrar.service 2>/dev/null || true
mkdir -p /etc/dartzos /etc/skel/.config
echo "2.0" > /etc/dartzos/version
echo "1.7" > /etc/dartzos/fondo-version
echo "2.0" > /etc/skel/.config/dartzos-version

echo ">>> DartzOS listo 🐶"
DZ_FIN
chmod +x /usr/local/bin/* /usr/local/sbin/* 2>/dev/null || true
systemctl daemon-reload
echo "🐶 [3/4] Aspecto nuevo (dock, barra, tema, terminal, teclado)"
DARTZ_EN_VIVO=1 sh /tmp/dartz-hook.sh 2>&1 | grep -E '^>>>|^    ' || true
rm -f /tmp/dartz-hook.sh
systemctl restart mbpfan 2>/dev/null || true
echo "🐶 [4/4] Listo"
sync
echo
echo "✅ DartzOS actualizado. Al reiniciar veras el aspecto nuevo."
echo "   (Tu configuracion anterior queda guardada en ~/.config/dartzos-copia-antes-de-2.0)"
printf "¿Reiniciar ahora? [S/n] "
read -r R </dev/tty 2>/dev/null || R=n
case "$R" in n|N|no|NO) echo "Vale, reinicia cuando quieras.";; *) systemctl reboot;; esac

