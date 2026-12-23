// Stands in for Claude Code when the way to it is checked on Windows (tools/check_session.gd). It asks nobody anything:
// it writes down how it was called, and puts a ready ability where the wish says it should go.
using System;
using System.IO;
using System.Text;

class StandIn {
	// The session that stays open: one line in, one line out.
	static int Talk(string[] args) {
		var guide = "";
		foreach (var arg in args)
			if (arg.StartsWith("--system-prompt-file=")) guide = File.ReadAllText(arg.Substring(21), new UTF8Encoding(false)).Replace("\r", "");
		var input = new StreamReader(Console.OpenStandardInput(), new UTF8Encoding(false));
		Console.OutputEncoding = new UTF8Encoding(false);
		Console.WriteLine("{\"type\":\"system\",\"subtype\":\"init\"}");
		string line;
		for (var turn = 1; (line = input.ReadLine()) != null; turn++) {
			Console.Error.WriteLine("thinking");
			Console.WriteLine("{\"type\":\"result\",\"is_error\":false,\"result\":\"Here: {\\\"say\\\": \\\"" + line.Length + " letters, turn " + turn + ", " + guide.Length + " in the guide\\\"}\"}");
			Console.Out.Flush();
		}
		return 0;
	}

	static int Main(string[] args) {
		if (Array.IndexOf(args, "--input-format=stream-json") >= 0) return Talk(args);
		var log = new StringBuilder(Directory.GetCurrentDirectory() + "\n");
		foreach (var arg in args) log.Append(arg + "\n");
		log.Append("stdin:" + Console.In.ReadToEnd().Trim() + "\n");
		Console.OutputEncoding = new UTF8Encoding(false);
		if (args[0] == "auth") {
			Console.WriteLine("{\"loggedIn\": true, \"email\": \"somebody\"}");
			return 0;
		}
		File.WriteAllText(Environment.GetEnvironmentVariable("STAND_IN_LOG"), log.ToString());
		var words = args[1].Split(' ');
		if (words[0] != "Read") {
			Console.WriteLine("{\"type\":\"result\",\"is_error\":false,\"result\":\"Hello, you.\"}");
			return 0;
		}
		foreach (var line in File.ReadAllLines(words[1]))
			if (line.StartsWith("Write: "))
				File.Copy(Environment.GetEnvironmentVariable("STAND_IN_ANSWER"), line.Substring(7).Trim());
		Console.WriteLine("{\"type\":\"result\",\"is_error\":false,\"result\":\"It's done, na\u00efve \\\"quotes\\\" and all.\"}");
		return 0;
	}
}
