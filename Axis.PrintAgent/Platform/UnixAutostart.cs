namespace Axis.PrintAgent.Platform;

/// <summary>
/// Registra o agente para iniciar com a sessão do usuário no Linux (XDG autostart)
/// e no macOS (LaunchAgent). Sem privilégios de administrador.
/// </summary>
internal static class UnixAutostart
{
    public static void EnsureRegistered()
    {
        try
        {
            var exe = Environment.ProcessPath;
            if (string.IsNullOrWhiteSpace(exe) || !File.Exists(exe)) return;
            if (Path.GetFileName(exe).StartsWith("dotnet", StringComparison.OrdinalIgnoreCase)) return;
            var home = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);

            if (OperatingSystem.IsMacOS())
            {
                var dir = Path.Combine(home, "Library", "LaunchAgents");
                Directory.CreateDirectory(dir);
                var plist = Path.Combine(dir, "com.axis.printagent.plist");
                var conteudo = $"""
                    <?xml version="1.0" encoding="UTF-8"?>
                    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
                    <plist version="1.0">
                    <dict>
                      <key>Label</key><string>com.axis.printagent</string>
                      <key>ProgramArguments</key><array><string>{exe}</string></array>
                      <key>RunAtLoad</key><true/>
                      <key>KeepAlive</key><true/>
                    </dict>
                    </plist>
                    """;
                if (!File.Exists(plist) || File.ReadAllText(plist) != conteudo) File.WriteAllText(plist, conteudo);
            }
            else if (OperatingSystem.IsLinux())
            {
                var dir = Path.Combine(home, ".config", "autostart");
                Directory.CreateDirectory(dir);
                var desktop = Path.Combine(dir, "axis-print-agent.desktop");
                var conteudo = $"""
                    [Desktop Entry]
                    Type=Application
                    Name=Axis Print Agent
                    Comment=Agente de impressão do Axis
                    Exec="{exe}"
                    Terminal=false
                    X-GNOME-Autostart-enabled=true
                    """;
                if (!File.Exists(desktop) || File.ReadAllText(desktop) != conteudo) File.WriteAllText(desktop, conteudo);
            }
        }
        catch
        {
            // Falha silenciosa: o agente funciona, só não auto-inicia.
        }
    }
}
