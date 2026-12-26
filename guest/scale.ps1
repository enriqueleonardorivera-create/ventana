# Runs in the user's session: sets the scaling (percent) of the main monitor, as Settings > Display does.
# Windows has no public API for this; DisplayConfig packets -3 (get) and -4 (set) are what Settings uses.
param([int]$Percent = 200)
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Scale {
  [DllImport("user32.dll")] static extern int GetDisplayConfigBufferSizes(uint flags, out uint paths, out uint modes);
  [DllImport("user32.dll")] static extern int QueryDisplayConfig(uint flags, ref uint nPaths, byte[] paths, ref uint nModes, byte[] modes, IntPtr topology);
  [DllImport("user32.dll")] static extern int DisplayConfigGetDeviceInfo(byte[] packet);
  [DllImport("user32.dll")] static extern int DisplayConfigSetDeviceInfo(byte[] packet);
  static readonly int[] Steps = {100,125,150,175,200,225,250,300,350,400,450,500};
  static byte[] Packet(int type, int size, byte[] path) {
    byte[] p = new byte[size];
    BitConverter.GetBytes(type).CopyTo(p, 0); BitConverter.GetBytes(size).CopyTo(p, 4);
    Array.Copy(path, 0, p, 8, 8); Array.Copy(path, 8, p, 16, 4);   // adapter LUID, source id
    return p;
  }
  public static string Set(int percent) {
    int want = Array.IndexOf(Steps, percent); if (want < 0) return "RESULT=FAILED unsupported percentage";
    uint np, nm; int r = GetDisplayConfigBufferSizes(2, out np, out nm); if (r != 0) return "RESULT=FAILED sizes " + r;
    byte[] paths = new byte[np * 72], modes = new byte[nm * 64];
    r = QueryDisplayConfig(2, ref np, paths, ref nm, modes, IntPtr.Zero); if (r != 0) return "RESULT=FAILED query " + r;
    byte[] get = Packet(-3, 32, paths);
    r = DisplayConfigGetDeviceInfo(get); if (r != 0) return "RESULT=FAILED get " + r;
    int min = BitConverter.ToInt32(get, 20), max = BitConverter.ToInt32(get, 28), recommended = -min;
    int relative = Math.Max(min, Math.Min(max, want - recommended));
    byte[] set = Packet(-4, 24, paths);
    BitConverter.GetBytes(relative).CopyTo(set, 20);
    r = DisplayConfigSetDeviceInfo(set);
    return r == 0 ? "scale=" + Steps[recommended + relative] + "\nRESULT=OK" : "RESULT=FAILED set " + r;
  }
}
"@
[Scale]::Set($Percent)
