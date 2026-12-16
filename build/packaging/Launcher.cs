using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Collections.ObjectModel;
using System.Globalization;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Host;
using System.Management.Automation.Runspaces;
using System.Text;
using System.Threading;

namespace WinTrashLauncher
{
    // ------------------------------------------------------------------
    // Minimal console host for the in-process PowerShell runtime.
    // It gives the hosted script a real Read-Host / Write-Host so the
    // interactive console flows keep working.
    // ------------------------------------------------------------------
    internal sealed class RawUi : PSHostRawUserInterface
    {
        public override ConsoleColor ForegroundColor { get { return Console.ForegroundColor; } set { try { Console.ForegroundColor = value; } catch { } } }
        public override ConsoleColor BackgroundColor { get { return Console.BackgroundColor; } set { try { Console.BackgroundColor = value; } catch { } } }
        public override Coordinates CursorPosition { get { return new Coordinates(0, 0); } set { } }
        public override Coordinates WindowPosition { get { return new Coordinates(0, 0); } set { } }
        public override int CursorSize { get { return 25; } set { } }
        public override Size BufferSize { get { return new Size(120, 30); } set { } }
        public override Size WindowSize { get { return new Size(120, 30); } set { } }
        public override Size MaxWindowSize { get { return new Size(120, 30); } }
        public override Size MaxPhysicalWindowSize { get { return new Size(120, 30); } }
        public override bool KeyAvailable { get { return false; } }
        public override string WindowTitle { get { return "WinTrash"; } set { } }

        public override void FlushInputBuffer()
        {
            try { while (Console.KeyAvailable) { Console.ReadKey(true); } } catch { }
        }

        public override KeyInfo ReadKey(ReadKeyOptions options)
        {
            ConsoleKeyInfo k = Console.ReadKey(true);
            return new KeyInfo((int)k.Key, k.KeyChar, (ControlKeyStates)0, true);
        }

        public override void SetBufferContents(Coordinates origin, BufferCell[,] contents)
        {
            if (contents == null) { return; }
            for (int y = 0; y < contents.GetLength(0); y++)
            {
                for (int x = 0; x < contents.GetLength(1); x++)
                {
                    Console.Write(contents[y, x].Character);
                }
                Console.WriteLine();
            }
        }

        public override void SetBufferContents(Rectangle rectangle, BufferCell fill)
        {
        }

        public override BufferCell[,] GetBufferContents(Rectangle rectangle)
        {
            int rows = Math.Max(1, rectangle.Bottom - rectangle.Top);
            int cols = Math.Max(1, rectangle.Right - rectangle.Left);
            return new BufferCell[rows, cols];
        }

        public override void ScrollBufferContents(Rectangle source, Coordinates destination, Rectangle clip, BufferCell fill)
        {
        }
    }

    internal sealed class Ui : PSHostUserInterface
    {
        private readonly RawUi _raw = new RawUi();

        public override PSHostRawUserInterface RawUI { get { return _raw; } }
        public override bool SupportsVirtualTerminal { get { return false; } }

        public override string ReadLine() { return Console.ReadLine(); }

        public override System.Security.SecureString ReadLineAsSecureString()
        {
            string s = Console.ReadLine();
            System.Security.SecureString ss = new System.Security.SecureString();
            if (s != null) { foreach (char c in s) { ss.AppendChar(c); } ss.MakeReadOnly(); }
            return ss;
        }

        public override void Write(string value) { if (value != null) { Console.Out.Write(value); } }

        public override void Write(ConsoleColor foregroundColor, ConsoleColor backgroundColor, string value)
        {
            ConsoleColor fg = Console.ForegroundColor;
            ConsoleColor bg = Console.BackgroundColor;
            try { Console.ForegroundColor = foregroundColor; Console.BackgroundColor = backgroundColor; } catch { }
            if (value != null) { Console.Out.Write(value); }
            try { Console.ForegroundColor = fg; Console.BackgroundColor = bg; } catch { }
        }

        public override void WriteLine(string value) { if (value != null) { Console.Out.WriteLine(value); } }

        public override void WriteLine(ConsoleColor foregroundColor, ConsoleColor backgroundColor, string value)
        {
            ConsoleColor fg = Console.ForegroundColor;
            ConsoleColor bg = Console.BackgroundColor;
            try { Console.ForegroundColor = foregroundColor; Console.BackgroundColor = backgroundColor; } catch { }
            if (value != null) { Console.Out.WriteLine(value); }
            try { Console.ForegroundColor = fg; Console.BackgroundColor = bg; } catch { }
        }

        public override void WriteErrorLine(string value) { if (value != null) { Console.Error.WriteLine(value); } }
        public override void WriteDebugLine(string message) { }
        public override void WriteVerboseLine(string message) { }
        public override void WriteWarningLine(string message) { if (message != null) { Console.Out.WriteLine(message); } }
        public override void WriteProgress(long sourceId, ProgressRecord record) { }

        // Read-Host arrives here: the host must answer with the typed line.
        public override Dictionary<string, PSObject> Prompt(string caption, string message, Collection<FieldDescription> descriptions)
        {
            Dictionary<string, PSObject> result = new Dictionary<string, PSObject>();
            if (descriptions == null || descriptions.Count == 0) { return result; }
            if (caption != null) { Console.Out.WriteLine(caption); }
            if (message != null) { Console.Out.Write(message); }
            string line = Console.ReadLine();
            if (line == null) { line = string.Empty; }
            FieldDescription target = null;
            foreach (FieldDescription fd in descriptions)
            {
                if (fd != null && (fd.Name == "Prompt" || fd.Name == "Response")) { target = fd; break; }
            }
            if (target == null) { target = descriptions[0]; }
            foreach (FieldDescription fd in descriptions)
            {
                if (fd == null) { continue; }
                result[fd.Name] = (fd == target) ? (PSObject)line : (PSObject)string.Empty;
            }
            return result;
        }

        public override PSCredential PromptForCredential(string caption, string message, string userName, string targetName)
        {
            throw new NotSupportedException("credential");
        }

        public override PSCredential PromptForCredential(string caption, string message, string userName, string targetName, PSCredentialTypes allowedCredentialTypes, PSCredentialUIOptions options)
        {
            throw new NotSupportedException("credential");
        }

        public override int PromptForChoice(string caption, string message, Collection<ChoiceDescription> choices, int defaultChoice)
        {
            if (choices == null || choices.Count == 0) { return 0; }
            if (caption != null) { Console.Out.WriteLine(caption); }
            if (message != null) { Console.Out.WriteLine(message); }
            for (int i = 0; i < choices.Count; i++)
            {
                Console.Out.WriteLine("[" + (i + 1) + "] " + choices[i].Label);
            }
            Console.Out.Write("Choice [1-" + choices.Count + "]: ");
            string line = Console.ReadLine();
            int idx = defaultChoice;
            int n;
            if (!string.IsNullOrEmpty(line) && int.TryParse(line.Trim(), out n) && n >= 1 && n <= choices.Count)
            {
                idx = n - 1;
            }
            return idx;
        }
    }

    internal sealed class ConsoleHost : PSHost
    {
        private readonly Ui _ui = new Ui();
        private readonly Guid _instance = Guid.NewGuid();

        public override string Name { get { return "WinTrashHost"; } }
        public override Version Version { get { return new Version(1, 0); } }
        public override Guid InstanceId { get { return _instance; } }
        public override CultureInfo CurrentCulture { get { return CultureInfo.CurrentCulture; } }
        public override CultureInfo CurrentUICulture { get { return CultureInfo.CurrentUICulture; } }
        public override PSHostUserInterface UI { get { return _ui; } }
        public override PSObject PrivateData { get { return null; } }
        public override void EnterNestedPrompt() { }
        public override void ExitNestedPrompt() { }
        public override void NotifyBeginApplication() { }
        public override void NotifyEndApplication() { }
        public override void SetShouldExit(int exitCode) { Environment.ExitCode = exitCode; }
    }

    // ------------------------------------------------------------------
    // Launcher core
    // ------------------------------------------------------------------
    internal static class Core
    {
        internal const string ScriptFileName = "WinTrash.ps1";

        // The windowed build has no console of its own. In command-line mode
        // we borrow the console of the shell that started us so the output
        // of the script still reaches the terminal.
        internal static void BindParentConsole()
        {
            try
            {
                if (!AttachConsole(-1)) { return; }
            }
            catch { return; }
            try
            {
                FileStream outFs = new FileStream("CONOUT$", FileMode.Open, FileAccess.Write, FileShare.ReadWrite);
                StreamWriter outWriter = new StreamWriter(outFs, new UTF8Encoding(false));
                outWriter.AutoFlush = true;
                Console.SetOut(outWriter);
            }
            catch { }
            try
            {
                FileStream errFs = new FileStream("CONOUT$", FileMode.Open, FileAccess.Write, FileShare.ReadWrite);
                StreamWriter errWriter = new StreamWriter(errFs, new UTF8Encoding(false));
                errWriter.AutoFlush = true;
                Console.SetError(errWriter);
            }
            catch { }
        }

        [System.Runtime.InteropServices.DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool AttachConsole(int processId);

        internal static string Quote(string a)
        {
            if (a == null || a.Length == 0) { return "\"\""; }
            bool need = false;
            for (int i = 0; i < a.Length; i++)
            {
                char c = a[i];
                if (c == ' ' || c == '\t' || c == '"' || c == '\'') { need = true; break; }
            }
            if (!need) { return a; }
            StringBuilder sb = new StringBuilder();
            sb.Append('"');
            int slashes = 0;
            for (int i = 0; i < a.Length; i++)
            {
                char c = a[i];
                if (c == (char)92) { slashes++; continue; }
                if (c == '"')
                {
                    sb.Append((char)92, slashes * 2 + 1);
                    sb.Append('"');
                    slashes = 0;
                    continue;
                }
                if (slashes > 0) { sb.Append((char)92, slashes); slashes = 0; }
                sb.Append(c);
            }
            sb.Append((char)92, slashes * 2);
            sb.Append('"');
            return sb.ToString();
        }

        // Drop PowerShell host switches that mean nothing here and pull out
        // -File <script> so an elevated relaunch of the exe keeps working.
        internal static List<string> ParseArgs(string[] raw, out string scriptPath)
        {
            List<string> passthrough = new List<string>();
            scriptPath = null;
            for (int i = 0; i < raw.Length; i++)
            {
                string a = raw[i];
                if (a == null) { continue; }
                string low = a.ToLowerInvariant();
                if (low == "-file" || low == "--file")
                {
                    if (i + 1 < raw.Length) { scriptPath = raw[i + 1].Trim('"'); i++; }
                    continue;
                }
                if (low.StartsWith("-file:", StringComparison.Ordinal))
                {
                    scriptPath = a.Substring(6).Trim('"');
                    continue;
                }
                if (low == "-executionpolicy" || low == "-windowstyle" || low == "-encodedcommand")
                {
                    i++;
                    continue;
                }
                if (low.StartsWith("-executionpolicy:", StringComparison.Ordinal) ||
                    low.StartsWith("-windowstyle:", StringComparison.Ordinal) ||
                    low.StartsWith("-encodedcommand:", StringComparison.Ordinal))
                {
                    continue;
                }
                if (low == "-noprofile" || low == "-noexit" || low == "-sta" ||
                    low == "-mta" || low == "-noninteractive" || low == "-nologo")
                {
                    continue;
                }
                passthrough.Add(a);
            }
            return passthrough;
        }

        internal static bool IsGuiMode(List<string> args)
        {
            bool hasAction = false;
            bool actionGui = false;
            bool noGui = false;
            for (int i = 0; i < args.Count; i++)
            {
                string low = args[i].ToLowerInvariant();
                if (low == "-nogui") { noGui = true; }
                if (low == "-action")
                {
                    hasAction = true;
                    if (i + 1 < args.Count && args[i + 1].ToLowerInvariant() == "gui") { actionGui = true; }
                }
                else if (low.StartsWith("-action:", StringComparison.Ordinal))
                {
                    hasAction = true;
                    if (low.Substring(8).Trim('"') == "gui") { actionGui = true; }
                }
            }
            if (noGui) { return false; }
            if (!hasAction) { return true; }
            return actionGui;
        }

        internal static string FindScript(string explicitPath)
        {
            if (!string.IsNullOrEmpty(explicitPath))
            {
                if (File.Exists(explicitPath)) { return Path.GetFullPath(explicitPath); }
                return null;
            }
            string exeDir = AppDomain.CurrentDomain.BaseDirectory;
            string p = Path.Combine(exeDir, ScriptFileName);
            if (File.Exists(p)) { return p; }
            return null;
        }

        internal static int RunScript(string scriptPath, List<string> args)
        {
            StringBuilder sb = new StringBuilder();
            sb.Append("& '");
            sb.Append(scriptPath.Replace("'", "''"));
            sb.Append("'");
            for (int i = 0; i < args.Count; i++)
            {
                sb.Append(' ');
                sb.Append(Quote(args[i]));
            }
            string command = sb.ToString();

            int exitCode = 0;
            try
            {
                InitialSessionState iss = InitialSessionState.CreateDefault();
                using (Runspace rs = RunspaceFactory.CreateRunspace(new ConsoleHost(), iss))
                {
                    // STA so the WPF GUI runs inside this process.
                    try { rs.ApartmentState = ApartmentState.STA; } catch { }
                    rs.Open();
                    using (PowerShell ps = PowerShell.Create())
                    {
                        ps.Runspace = rs;
                        ps.AddScript(command);
                        foreach (PSObject o in ps.Invoke())
                        {
                            if (o != null) { Console.Out.WriteLine(o.ToString()); }
                        }
                        foreach (ErrorRecord e in ps.Streams.Error)
                        {
                            if (e != null) { Console.Error.WriteLine(e.ToString()); }
                        }
                        if (ps.HadErrors) { exitCode = 1; }
                    }
                    rs.Close();
                }
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine("WinTrash: cannot run the PowerShell runtime.");
                Console.Error.WriteLine(ex.ToString());
                exitCode = 2;
            }
            return exitCode;
        }

        internal static int Main(string[] rawArgs)
        {
            try { Console.OutputEncoding = new UTF8Encoding(false); } catch { }

            string explicitScript;
            List<string> args = ParseArgs(rawArgs, out explicitScript);

            if (!IsGuiMode(args)) { BindParentConsole(); }

            string scriptPath = FindScript(explicitScript);
            if (scriptPath == null)
            {
                Console.Error.WriteLine("WinTrash: " + ScriptFileName + " was not found next to this executable.");
                Console.Error.WriteLine("Keep WinTrash.exe and " + ScriptFileName + " in the same folder.");
                return 3;
            }

            int code = 2;
            Thread worker = null;
            worker = new Thread(delegate()
            {
                code = RunScript(scriptPath, args);
            });
            worker.SetApartmentState(ApartmentState.STA);
            worker.IsBackground = false;
            worker.Start();
            worker.Join();
            return code;
        }
    }
}
