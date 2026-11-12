#if AXIS_WINFORMS
using System.Diagnostics;
using System.Runtime.Versioning;
using Axis.PrintAgent.Configuration;
using Axis.PrintAgent.Platform;
using Axis.PrintAgent.SignalR;

namespace Axis.PrintAgent.UI;

/// <summary>
/// Ícone na bandeja do Windows (área de notificação) com status e menu.
/// Roda o loop de mensagens na thread chamadora (precisa ser STA).
/// </summary>
[SupportedOSPlatform("windows")]
internal static class TrayHost
{
    public static void Run(AgentConnection conexao, AgentConfig config, Action sair)
    {
        ApplicationConfiguration.Initialize();

        var icone = CarregarIcone();
        var tray = new NotifyIcon { Icon = icone, Visible = true, Text = "Axis Print Agent" };

        var itemStatus = new ToolStripMenuItem("Axis Print Agent") { Enabled = false };
        var itemAbrir = new ToolStripMenuItem("Abrir Axis", null, (_, _) => AbrirAxis(config));
        var itemParear = new ToolStripMenuItem("Parear / Reparear...", null, (_, _) => Reparear(config, tray, sair));
        var itemAuto = new ToolStripMenuItem("Iniciar com o Windows") { Checked = true, CheckOnClick = true };
        itemAuto.CheckedChanged += (_, _) =>
        {
            if (itemAuto.Checked) WindowsAutostart.EnsureRegistered(); else WindowsAutostart.Remove();
        };
        var itemSair = new ToolStripMenuItem("Sair", null, (_, _) =>
        {
            tray.Visible = false;
            sair();
            Application.ExitThread();
        });

        var menu = new ContextMenuStrip();
        menu.Items.AddRange(new ToolStripItem[]
        {
            itemStatus, new ToolStripSeparator(), itemAbrir, itemParear, itemAuto, new ToolStripSeparator(), itemSair
        });
        tray.ContextMenuStrip = menu;
        tray.DoubleClick += (_, _) => AbrirAxis(config);

        void Atualizar()
        {
            string texto;
            if (!config.Pareado) texto = "Não pareado";
            else texto = conexao.Conectado ? "Conectado" : "Desconectado (reconectando...)";
            itemStatus.Text = "Axis Print Agent — " + texto;
            tray.Text = ("Axis Print Agent — " + texto).Substring(0, Math.Min(63, ("Axis Print Agent — " + texto).Length));
        }

        var timer = new System.Windows.Forms.Timer { Interval = 3000 };
        timer.Tick += (_, _) => Atualizar();
        timer.Start();
        Atualizar();

        if (!config.Pareado)
            tray.ShowBalloonTip(4000, "Axis Print Agent", "Agente não pareado. Clique com o botão direito > Parear.", ToolTipIcon.Warning);

        Application.Run();

        timer.Dispose();
        tray.Dispose();
    }

    private static Icon CarregarIcone()
    {
        try
        {
            using var s = typeof(TrayHost).Assembly.GetManifestResourceStream("axis.ico");
            if (s is not null) return new Icon(s);
        }
        catch { /* usa o ícone do exe */ }
        return Icon.ExtractAssociatedIcon(Environment.ProcessPath!) ?? SystemIcons.Application;
    }

    private static void AbrirAxis(AgentConfig config)
    {
        if (string.IsNullOrWhiteSpace(config.ServerUrl)) return;
        try { Process.Start(new ProcessStartInfo(config.ServerUrl) { UseShellExecute = true }); } catch { }
    }

    private static void Reparear(AgentConfig config, NotifyIcon tray, Action sair)
    {
        using var form = new PairingForm(AgentConfig.Load());
        if (form.ShowDialog() == DialogResult.OK && form.PareadoComSucesso)
        {
            // Reinicia o processo para carregar o novo pareamento.
            try { Process.Start(new ProcessStartInfo(Environment.ProcessPath!) { UseShellExecute = true }); } catch { }
            tray.Visible = false;
            sair();
            Application.ExitThread();
        }
    }
}
#endif
