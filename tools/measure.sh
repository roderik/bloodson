#!/bin/bash
# Repeatable benchmark for Bloodson: binary/bundle sizes, warm launch latency,
# live 30 s CPU/wakeups, and physical memory footprint alongside Sonos.app.
# Sends no write commands to speakers and never touches Sonos.app.
#
# Usage: tools/measure.sh [--app PATH] [--secs N] [--detail]
set -euo pipefail

cd "$(dirname "$0")/.."
APP="dist/Bloodson.app"
SECS=30
DETAIL=0
while [ $# -gt 0 ]; do
    case "$1" in
        --app) APP="$2"; shift 2 ;;
        --secs) SECS="$2"; shift 2 ;;
        --detail) DETAIL=1; shift ;;
        *) echo "usage: $0 [--app PATH] [--secs N] [--detail]" >&2; exit 2 ;;
    esac
done

BIN="$APP/Contents/MacOS/Bloodson"
ICON="$APP/Contents/Resources/AppIcon.icns"
[ -x "$BIN" ] || { echo "missing binary: $BIN (run scripts/package.sh first)" >&2; exit 1; }

echo "=== Bloodson Measure ($(git rev-parse --short HEAD) $(uname -m) macOS $(sw_vers -productVersion)) ==="

# 1. Sizes
BIN_BYTES=$(stat -f %z "$BIN")
ICON_BYTES=0
[ -f "$ICON" ] && ICON_BYTES=$(stat -f %z "$ICON")
APP_BYTES=$(find "$APP" -type f -exec stat -f %z {} + | awk '{s+=$1} END {print s+0}')
ZIP_PATH=$(ls -t dist/Bloodson-*.zip 2>/dev/null | head -1 || true)
ZIP_BYTES=0
[ -n "$ZIP_PATH" ] && ZIP_BYTES=$(stat -f %z "$ZIP_PATH")
SONOS_BYTES=0
[ -d /Applications/Sonos.app ] && SONOS_BYTES=$(find /Applications/Sonos.app -type f -exec stat -f %z {} + 2>/dev/null | awk '{s+=$1} END {print s+0}')

python3 - "$BIN" "$BIN_BYTES" "$ICON_BYTES" "$APP_BYTES" "$ZIP_BYTES" "$SONOS_BYTES" <<'PY'
import re, subprocess, sys
bin_path, bin_b, icon_b, app_b, zip_b, sonos_b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6])
out = subprocess.check_output(['size', '-m', bin_path], text=True)
secs = {}
seg = ""
for line in out.splitlines():
    m = re.match(r'^Segment (\S+):\s+(\d+)', line)
    if m:
        seg = m.group(1)
        secs[seg] = int(m.group(2))
    m2 = re.match(r'^\s+Section (\S+):\s+(\d+)', line)
    if m2:
        secs[f"{seg}.{m2.group(1)}"] = int(m2.group(2))
print(f"binary_bytes:      {bin_b:,} ({bin_b/1e6:.3f} MB)")
print(f"  __text:          {secs.get('__TEXT.__text', 0):,}")
print(f"  __TEXT.__const:  {secs.get('__TEXT.__const', 0):,}")
print(f"  __blood_loc:     {secs.get('__TEXT.__blood_loc', 0):,}")
print(f"  __blood_blame:   {secs.get('__TEXT.__blood_blame', 0):,}")
print(f"  __LINKEDIT:      {secs.get('__LINKEDIT', 0):,}")
print(f"icon_bytes:        {icon_b:,} ({icon_b/1e3:.1f} KB)")
print(f"bundle_bytes:      {app_b:,} ({app_b/1e6:.3f} MB)")
if zip_b:
    print(f"zip_bytes:         {zip_b:,} ({zip_b/1e6:.3f} MB)")
if sonos_b:
    print(f"official_app:      {sonos_b:,} ({sonos_b/1e6:.1f} MB)  ratio_bundle={sonos_b/app_b:.1f}x  ratio_bin={sonos_b/bin_b:.1f}x")
PY

# 2. Warm launch + live CPU/wakeups/memory measurement over SECS seconds
python3 - "$BIN" "$SECS" "$DETAIL" <<'PY'
import ctypes, os, signal, subprocess, sys, time

bin_path = sys.argv[1]
secs = int(sys.argv[2])
detail = int(sys.argv[3])

libsys = ctypes.CDLL('/usr/lib/libSystem.B.dylib')
cg = ctypes.CDLL('/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics')
cf = ctypes.CDLL('/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation')

class RusageInfoV4(ctypes.Structure):
    _fields_ = [
        ('ri_uuid', ctypes.c_uint8 * 16),
        ('ri_user_time', ctypes.c_uint64),
        ('ri_system_time', ctypes.c_uint64),
        ('ri_pkg_idle_wkups', ctypes.c_uint64),
        ('ri_interrupt_wkups', ctypes.c_uint64),
        ('ri_pageins', ctypes.c_uint64),
        ('ri_wired_size', ctypes.c_uint64),
        ('ri_resident_size', ctypes.c_uint64),
        ('ri_phys_footprint', ctypes.c_uint64),
        ('ri_proc_start_abstime', ctypes.c_uint64),
        ('ri_proc_exit_abstime', ctypes.c_uint64),
        ('ri_child_user_time', ctypes.c_uint64),
        ('ri_child_system_time', ctypes.c_uint64),
        ('ri_child_pkg_idle_wkups', ctypes.c_uint64),
        ('ri_child_interrupt_wkups', ctypes.c_uint64),
        ('ri_child_pageins', ctypes.c_uint64),
        ('ri_child_elapsed_abstime', ctypes.c_uint64),
        ('ri_diskio_bytesread', ctypes.c_uint64),
        ('ri_diskio_byteswritten', ctypes.c_uint64),
        ('ri_cpu_time_qos_default', ctypes.c_uint64),
        ('ri_cpu_time_qos_maintenance', ctypes.c_uint64),
        ('ri_cpu_time_qos_background', ctypes.c_uint64),
        ('ri_cpu_time_qos_utility', ctypes.c_uint64),
        ('ri_cpu_time_qos_legacy', ctypes.c_uint64),
        ('ri_cpu_time_qos_user_initiated', ctypes.c_uint64),
        ('ri_cpu_time_qos_user_interactive', ctypes.c_uint64),
        ('ri_billed_system_time', ctypes.c_uint64),
        ('ri_serviced_system_time', ctypes.c_uint64),
        ('ri_logical_writes', ctypes.c_uint64),
        ('ri_lifetime_max_phys_footprint', ctypes.c_uint64),
        ('ri_instructions', ctypes.c_uint64),
        ('ri_cycles', ctypes.c_uint64),
        ('ri_billed_energy', ctypes.c_uint64),
        ('ri_serviced_energy', ctypes.c_uint64),
        ('ri_interval_max_phys_footprint', ctypes.c_uint64),
        ('ri_runnable_time', ctypes.c_uint64),
    ]

class MachTimebaseInfo(ctypes.Structure):
    _fields_ = [('numer', ctypes.c_uint32), ('denom', ctypes.c_uint32)]

tb = MachTimebaseInfo()
libsys.mach_timebase_info(ctypes.byref(tb))
scale_ns = tb.numer / tb.denom

# CoreGraphics window presence check (layer 0, onscreen, owned by pid)
cg.CGWindowListCopyWindowInfo.argtypes = [ctypes.c_uint32, ctypes.c_uint32]
cg.CGWindowListCopyWindowInfo.restype = ctypes.c_void_p
cf.CFArrayGetCount.argtypes = [ctypes.c_void_p]
cf.CFArrayGetCount.restype = ctypes.c_long
cf.CFArrayGetValueAtIndex.argtypes = [ctypes.c_void_p, ctypes.c_long]
cf.CFArrayGetValueAtIndex.restype = ctypes.c_void_p
cf.CFDictionaryGetValue.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
cf.CFDictionaryGetValue.restype = ctypes.c_void_p
cf.CFNumberGetValue.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
cf.CFNumberGetValue.restype = ctypes.c_bool
cf.CFRelease.argtypes = [ctypes.c_void_p]
cf.CFStringCreateWithCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_uint32]
cf.CFStringCreateWithCString.restype = ctypes.c_void_p

kPID = cf.CFStringCreateWithCString(None, b"kCGWindowOwnerPID", 0x08000100)
kLayer = cf.CFStringCreateWithCString(None, b"kCGWindowLayer", 0x08000100)
kBounds = cf.CFStringCreateWithCString(None, b"kCGWindowBounds", 0x08000100)
kHeight = cf.CFStringCreateWithCString(None, b"Height", 0x08000100)

def has_visible_window(pid):
    arr = cg.CGWindowListCopyWindowInfo(1, 0) # kCGWindowListOptionOnScreenOnly
    if not arr:
        return False
    try:
        n = cf.CFArrayGetCount(arr)
        val = ctypes.c_int64()
        hval = ctypes.c_double()
        for i in range(n):
            d = cf.CFArrayGetValueAtIndex(arr, i)
            p_num = cf.CFDictionaryGetValue(d, kPID)
            if not p_num or not cf.CFNumberGetValue(p_num, 4, ctypes.byref(val)) or val.value != pid:
                continue
            l_num = cf.CFDictionaryGetValue(d, kLayer)
            if not l_num or not cf.CFNumberGetValue(l_num, 4, ctypes.byref(val)) or val.value != 0:
                continue
            b = cf.CFDictionaryGetValue(d, kBounds)
            if not b:
                continue
            h_num = cf.CFDictionaryGetValue(b, kHeight)
            if h_num and cf.CFNumberGetValue(h_num, 13, ctypes.byref(hval)) and hval.value > 300.0:
                return True
        return False
    finally:
        cf.CFRelease(arr)

def rusage(pid):
    info = RusageInfoV4()
    rc = libsys.proc_pid_rusage(pid, 4, ctypes.byref(info))
    if rc != 0:
        raise OSError(f"proc_pid_rusage({pid})={rc}")
    return info

def cpu_s(info):
    return (info.ri_user_time + info.ri_system_time) * scale_ns / 1e9

def find_sonos():
    try:
        out = subprocess.check_output(['pgrep', '-x', 'Sonos'], text=True).split()
        return int(out[0]) if out else None
    except Exception:
        return None

sonos_pid = find_sonos()

devnull = open(os.devnull, 'wb')
t0 = time.monotonic()
proc = subprocess.Popen([bin_path], stdout=devnull, stderr=devnull)
t_vis = None
try:
    deadline = t0 + 10.0
    while time.monotonic() < deadline:
        if has_visible_window(proc.pid):
            t_vis = time.monotonic() - t0
            break
        if proc.poll() is not None:
            raise RuntimeError(f"Bloodson exited early with {proc.returncode}")
        time.sleep(0.005)
    print(f"launch_visible_ms: {t_vis*1000:.1f}" if t_vis is not None else "launch_visible_ms: TIMEOUT")

    # Let startup settle (matches usage.sh's 12 s warmup)
    warmup = max(0.0, 12.0 - (time.monotonic() - t0))
    time.sleep(warmup)

    b0 = rusage(proc.pid)
    s0 = rusage(sonos_pid) if sonos_pid else None
    t_start = time.monotonic()
    time.sleep(secs)
    elapsed = time.monotonic() - t_start
    b1 = rusage(proc.pid)
    s1 = rusage(sonos_pid) if sonos_pid else None

    b_cpu = cpu_s(b1) - cpu_s(b0)
    b_user = (b1.ri_user_time - b0.ri_user_time) * scale_ns / 1e9
    b_sys = (b1.ri_system_time - b0.ri_system_time) * scale_ns / 1e9
    b_wkups = b1.ri_interrupt_wkups - b0.ri_interrupt_wkups
    b_idle_wkups = b1.ri_pkg_idle_wkups - b0.ri_pkg_idle_wkups
    print(f"window_secs:       {elapsed:.2f}")
    print(f"bloodson_cpu_s:    {b_cpu:.4f} (user={b_user:.4f} sys={b_sys:.4f}, {b_cpu*1000:.2f} ms/{secs}s, {b_cpu/elapsed*100:.3f}%)")
    print(f"bloodson_wakeups:  interrupt={b_wkups} ({b_wkups/elapsed:.2f}/s) pkg_idle={b_idle_wkups} ({b_idle_wkups/elapsed:.2f}/s)")
    print(f"bloodson_phys_mb:  {b1.ri_phys_footprint/1048576:.2f} MiB ({b1.ri_phys_footprint/1e6:.2f} MB)  peak={b1.ri_lifetime_max_phys_footprint/1048576:.2f} MiB ({b1.ri_lifetime_max_phys_footprint/1e6:.2f} MB)")

    if s0 and s1:
        s_cpu = cpu_s(s1) - cpu_s(s0)
        s_wkups = s1.ri_interrupt_wkups - s0.ri_interrupt_wkups
        print(f"sonos_cpu_s:       {s_cpu:.4f} ({s_cpu*1000:.2f} ms/{secs}s, {s_cpu/elapsed*100:.3f}%)  wakeups={s_wkups} ({s_wkups/elapsed:.2f}/s)")
        print(f"sonos_phys_mb:     {s1.ri_phys_footprint/1048576:.2f} MiB ({s1.ri_phys_footprint/1e6:.2f} MB)")

    top_out = subprocess.check_output(['top', '-l', '1', '-pid', str(proc.pid), '-stats', 'threads,ports'], text=True).strip().splitlines()[-1]
    print(f"bloodson_top:      {top_out.strip()}")

    vm = subprocess.check_output(['vmmap', '--summary', str(proc.pid)], text=True, stderr=subprocess.DEVNULL)
    for line in vm.splitlines():
        if 'Physical footprint' in line:
            print(f"vmmap:             {line.strip()}")
    if detail:
        print("\n=== vmmap top regions (resident > 1M) ===")
        in_tbl = False
        for line in vm.splitlines():
            if line.startswith('REGION TYPE'):
                in_tbl = True
                print(line)
                continue
            if in_tbl:
                if line.startswith('====='):
                    print(line)
                    continue
                if line.startswith('TOTAL'):
                    print(line)
                    in_tbl = False
                    continue
                if 'M ' in line:
                    print(line)
finally:
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
    devnull.close()
PY
