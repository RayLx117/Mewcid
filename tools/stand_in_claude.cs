// Stands in for Claude Code when the way to it is checked on Windows (tools/check_session.gd). It asks nobody anything:
// it writes down how it was called, and puts a ready ability where the wish says it should go.
using System;
using System.IO;
using System.Text;

class StandIn {
	static int Main(string[] args) {
		var log = new StringBuilder(Directory.GetCurrentDirectory() + "\n");
		foreach (var arg in args) log.Append(arg + "\n");
		log.Append("stdin:" + Console.In.ReadToEnd().Trim() + "\n");
		File.WriteAllText(Environment.GetEnvironmentVariable("STAND_IN_LOG"), log.ToString());
		var words = args[1].Split(' ');
		foreach (var line in File.ReadAllLines(words[1]))
			if (line.StartsWith("Write: "))
				File.Copy(Environment.GetEnvironmentVariable("STAND_IN_ANSWER"), line.Substring(7).Trim());
		Console.OutputEncoding = new UTF8Encoding(false);
		Console.WriteLine("{\"type\":\"result\",\"is_error\":false,\"result\":\"It's done, na\u00efve \\\"quotes\\\" and all.\"}");
		return 0;
	}
}
