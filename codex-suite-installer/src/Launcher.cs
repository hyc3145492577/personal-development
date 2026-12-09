using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

internal static class CodexSuiteLauncher
{
    [STAThread]
    private static int Main()
    {
        string root = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
        string script = Path.Combine(root, "Install.ps1");
        if (!File.Exists(script) || !File.Exists(Path.Combine(root, "Core.ps1")))
        {
            MessageBox.Show("Install.ps1 or Core.ps1 is missing. Extract the complete ZIP before running.", "Codex Suite Installer", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 2;
        }
        string powershell = Path.Combine(Environment.GetEnvironmentVariable("SystemRoot"), @"System32\WindowsPowerShell\v1.0\powershell.exe");
        try
        {
            var start = new ProcessStartInfo
            {
                FileName = powershell,
                Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File \"" + script + "\"",
                WorkingDirectory = root,
                UseShellExecute = true
            };
            using (Process process = Process.Start(start))
            {
                process.WaitForExit();
                return process.ExitCode;
            }
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Codex Suite Installer", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
