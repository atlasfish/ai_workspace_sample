using System;
using System.Text;

internal static class SshAskpass
{
    private static int Main()
    {
        string password = Environment.GetEnvironmentVariable("ARC_EMULATOR_SSH_PASSWORD");
        if (password == null) return 1;
        Console.OutputEncoding = new UTF8Encoding(false);
        Console.Write(password);
        return 0;
    }
}
