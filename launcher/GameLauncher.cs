using System;using System.IO;using System.Linq;using System.Text;using System.Collections.Generic;using System.Diagnostics;using System.Reflection;using System.Security.Cryptography;using System.Web.Script.Serialization;using System.Windows.Forms;
[assembly:AssemblyTitle("Donkey Kong Arcade PC-Port by edremix")]
[assembly:AssemblyProduct("Donkey Kong Arcade PC-Port")]
[assembly:AssemblyVersion("1.1.0.0")]
[assembly:AssemblyFileVersion("1.1.0.0")]

// One stable entry point. The shipped engine/runtime is never built or copied at startup.
public static class GameLauncher {
 static readonly string Install=AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);
 static readonly JavaScriptSerializer Json=new JavaScriptSerializer();
 static string DataRoot;static bool Managed;
 static string UserData(){return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"Godot","app_userdata","Donkey Kong – Neuimplementierung");}
 static string Sha(string file){using(var s=File.OpenRead(file))using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(s)).Replace("-","").ToLowerInvariant();}
 static string EmbeddedManifestHash(){using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("rom-manifest.json"))using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(s)).Replace("-","");}
 public static string Quote(string value){var b=new StringBuilder("\"");int slashes=0;foreach(char c in value){if(c=='\\'){slashes++;continue;}if(c=='"'){b.Append('\\',slashes*2+1);b.Append(c);}else{b.Append('\\',slashes);b.Append(c);}slashes=0;}b.Append('\\',slashes*2);b.Append('"');return b.ToString();}
 static string Join(IEnumerable<string> args){return String.Join(" ",args.Select(Quote));}
 static string Value(string[] args,string key){for(int i=0;i<args.Length;i++){if(args[i].StartsWith(key+"=",StringComparison.Ordinal))return args[i].Substring(key.Length+1);if(args[i]==key){if(i+1>=args.Length||args[i+1].StartsWith("--"))throw new Exception("Missing value for "+key);return args[i+1];}}return null;}
 static List<string> EngineArgs(string[] args){var output=new List<string>();for(int i=0;i<args.Length;i++){if(args[i]=="--prepare")continue;if(args[i]=="--data"||args[i]=="--game"){i++;continue;}if(args[i].StartsWith("--data=")||args[i].StartsWith("--game="))continue;output.Add(args[i]);}return output;}
 static void Progress(double n,string text){Console.WriteLine("progress "+n.ToString("0.##",System.Globalization.CultureInfo.InvariantCulture)+" "+text);Console.Out.Flush();}
 static void WriteLog(string text){if(String.IsNullOrEmpty(DataRoot))return;try{string dir=Path.Combine(DataRoot,"logs");Directory.CreateDirectory(dir);File.AppendAllText(Path.Combine(dir,"prepare.log"),text+Environment.NewLine,new UTF8Encoding(false));}catch{}}
 [System.Runtime.InteropServices.DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int id);
 static void RedirectOutput(int id,bool error){try{var h=GetStdHandle(id);if(h==IntPtr.Zero||h==new IntPtr(-1))return;var stream=new FileStream(new Microsoft.Win32.SafeHandles.SafeFileHandle(h,false),FileAccess.Write);var writer=new StreamWriter(stream,new UTF8Encoding(false)){AutoFlush=true};if(error)Console.SetError(writer);else Console.SetOut(writer);}catch{}}
 [STAThread] public static int Main(string[] args){
  bool prepare=args.Contains("--prepare");RedirectOutput(-11,false);RedirectOutput(-12,true);
  try {
   string requested=Environment.GetEnvironmentVariable("RECOMPLAUNCHER_DATA");
   if(String.IsNullOrWhiteSpace(requested))requested=Value(args,"--data");
   if(Environment.GetEnvironmentVariable("RECOMPLAUNCHER")=="1" && String.IsNullOrWhiteSpace(requested))throw new Exception("RecompLauncher must supply RECOMPLAUNCHER_DATA or --data.");
   Managed=!String.IsNullOrWhiteSpace(requested);
   DataRoot=Managed?Path.GetFullPath(requested):UserData();
   if(Managed && !Path.IsPathRooted(requested))throw new Exception("The data directory must be an absolute path.");
   if(DataRoot.TrimEnd('\\','/')==Path.GetPathRoot(DataRoot).TrimEnd('\\','/'))throw new Exception("Choose a game data folder, not a drive root.");
   string game=Value(args,"--game");
   if(prepare){Prepare(game);return 0;}
   string assets=Path.Combine(DataRoot,"game","assets");
   // Existing standalone installations still read their original adjacent assets and user files.
   if(!Managed && String.IsNullOrEmpty(game) && File.Exists(Path.Combine(Install,"assets","pixels.json")))assets=Path.Combine(Install,"assets");
   else {
    if(!String.IsNullOrEmpty(game))Prepare(game);
    if(!File.Exists(Path.Combine(assets,"pixels.json"))){
     bool unattended=Environment.GetEnvironmentVariable("RECOMPLAUNCHER")=="1"||args.Contains("--headless")||args.Contains("--self-test");
     if(unattended)throw new MissingCopyException("Game data is missing. Run Easy Setup with your supported dkong.zip.");
     using(var picker=new OpenFileDialog{Filter="Donkey Kong ROM archive (*.zip)|*.zip",Title="Select your supported US dkong.zip"}){if(picker.ShowDialog()!=DialogResult.OK)return 0;Prepare(picker.FileName);}
    }
   }
   return Play(EngineArgs(args),assets);
  } catch(MissingCopyException e){Console.Error.WriteLine("wrong-input game "+e.Message);WriteLog(e.Message);return 12;}
    catch(InvalidCopyException e){Console.Error.WriteLine("wrong-input game "+e.Message);WriteLog(e.Message);return 13;}
    catch(Exception e){Console.Error.WriteLine(e.Message);WriteLog(e.Message);return 14;}
 }
 sealed class MissingCopyException:Exception{public MissingCopyException(string s):base(s){}}
 sealed class InvalidCopyException:Exception{public InvalidCopyException(string s):base(s){}}
 public sealed class Prepared {public string fingerprint {get;set;}public string source {get;set;}public Dictionary<string,string> files {get;set;}}
 static string Fingerprint(){return "1:"+EmbeddedManifestHash()+":"+Sha(Path.Combine(Install,"tools","import-rom.cjs"));}
 static bool Current(string marker,string source){
  try {var m=Json.Deserialize<Prepared>(File.ReadAllText(marker));if(m==null||m.fingerprint!=Fingerprint()||m.files==null||m.files.Count==0)return false;if(source!=null && Sha(source)!=m.source)return false;foreach(var f in m.files){string path=Below(Path.Combine(DataRoot,"game"),f.Key);if(!File.Exists(path)||Sha(path)!=f.Value)return false;}return true;}catch{return false;}
 }
 static string Below(string root,string relative){string file=Path.GetFullPath(Path.Combine(root,relative));if(!file.StartsWith(Path.GetFullPath(root).TrimEnd('\\','/')+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid prepared-data path.");return file;}
 static void DeleteOwned(string root,string directory){string full=Path.GetFullPath(directory),prefix=Path.GetFullPath(root).TrimEnd('\\','/')+Path.DirectorySeparatorChar;if(!full.StartsWith(prefix,StringComparison.OrdinalIgnoreCase))throw new Exception("Cleanup path is outside the data folder.");if(Directory.Exists(full))Directory.Delete(full,true);}
 static void Prepare(string picked){
  string game=Path.Combine(DataRoot,"game"),cache=Path.Combine(DataRoot,"cache"),work=Path.Combine(cache,"prepare-work"),assets=Path.Combine(game,"assets"),previous=Path.Combine(game,"assets.previous"),marker=Path.Combine(game,"prepare.done"),kept=Path.Combine(game,"dkong.zip");
  Directory.CreateDirectory(game);Directory.CreateDirectory(cache);Directory.CreateDirectory(Path.Combine(DataRoot,"logs"));
  using(var log=new StreamWriter(Path.Combine(DataRoot,"logs","prepare.log"),false,new UTF8Encoding(false)))log.WriteLine("Starting ROM preparation.");
  using(var held=new FileStream(Path.Combine(cache,"prepare.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
   // Cancellation kills the complete process tree. Recover based on disk state, never a lock-folder flag.
   DeleteOwned(cache,work);
   if(!Directory.Exists(assets)&&Directory.Exists(previous))Directory.Move(previous,assets);
   else DeleteOwned(game,previous);
   string source=String.IsNullOrWhiteSpace(picked)?null:Path.GetFullPath(picked);
   if(source!=null && !File.Exists(source))throw new MissingCopyException("The selected ROM archive is missing. Pick your supported dkong.zip again.");
   if(Current(marker,source)){Progress(1,"Already built");return;}
   if(source==null){if(!File.Exists(kept))throw new MissingCopyException("Choose your supported US dkong.zip to prepare this game.");source=kept;}
   Progress(0.1,"Checking your ROM archive");
   try{RomArchive.Validate(source,null);}catch(Exception e){throw new InvalidCopyException(e.Message);}
   if(File.Exists(marker))File.Delete(marker);
   Directory.CreateDirectory(work);
   try {
    string chips=Path.Combine(work,"chips");Directory.CreateDirectory(chips);RomArchive.Validate(source,chips);
    // Retain a validated copy for update rebuilds even after the player removes their original.
    if(!String.Equals(source,kept,StringComparison.OrdinalIgnoreCase)){string copy=kept+".tmp";File.Copy(source,copy,true);if(File.Exists(kept))File.Replace(copy,kept,null);else File.Move(copy,kept);}
    Progress(0.35,"Converting graphics, layouts and music");
    RunConverter(chips,work);
    string generated=Path.Combine(work,"assets");
    if(!File.Exists(Path.Combine(generated,"pixels.json"))||!File.Exists(Path.Combine(generated,"boards.json"))||!File.Exists(Path.Combine(generated,"music","intro.wav")))throw new Exception("The ROM converter did not produce all required files.");
    Progress(0.85,"Committing prepared game data");
    if(Directory.Exists(assets))Directory.Move(assets,previous);
    Directory.Move(generated,assets);
    var done=new Prepared{fingerprint=Fingerprint(),source=Sha(kept),files=new Dictionary<string,string>()};
    foreach(var file in Directory.GetFiles(assets,"*",SearchOption.AllDirectories))done.files.Add(file.Substring(game.Length+1),Sha(file));
    File.WriteAllText(marker+".tmp",Json.Serialize(done),new UTF8Encoding(false));File.Move(marker+".tmp",marker);
    DeleteOwned(game,previous);Progress(1,"Game data is ready");
   } finally {DeleteOwned(cache,work);}
  }
 }
 static ProcessStartInfo Child(string exe,IEnumerable<string> args){var p=new ProcessStartInfo(exe,Join(args)){UseShellExecute=false,CreateNoWindow=true,WorkingDirectory=Install};if(Managed){
   // Godot initializes its user/cache directories before GDScript. Contain those engine-only writes too.
   foreach(var pair in new[]{new[]{"APPDATA",Path.Combine(DataRoot,"cache","engine-user")},new[]{"LOCALAPPDATA",Path.Combine(DataRoot,"cache","engine-local")}}){Directory.CreateDirectory(pair[1]);p.EnvironmentVariables[pair[0]]=pair[1];}
   string temp=Path.Combine(DataRoot,"cache","tmp");Directory.CreateDirectory(temp);p.EnvironmentVariables["TEMP"]=temp;p.EnvironmentVariables["TMP"]=temp;
   p.EnvironmentVariables["DKONG_DATA_DIR"]=DataRoot;
  }return p;}
 static void RunConverter(string chips,string output){var info=Child(Path.Combine(Install,"tools","node.exe"),new[]{Path.Combine(Install,"tools","import-rom.cjs"),chips,output});info.RedirectStandardOutput=true;info.RedirectStandardError=true;using(var p=Process.Start(info)){p.OutputDataReceived+=(s,e)=>{if(e.Data!=null)WriteLog(e.Data);};p.ErrorDataReceived+=(s,e)=>{if(e.Data!=null){WriteLog(e.Data);Console.Error.WriteLine(e.Data);}};p.BeginOutputReadLine();p.BeginErrorReadLine();p.WaitForExit();if(p.ExitCode!=0)throw new Exception("ROM conversion failed. Choose the supported US dkong.zip and try again.");}}
 static int Play(List<string> args,string assets){
  if(Managed){Directory.CreateDirectory(Path.Combine(DataRoot,"user"));Directory.CreateDirectory(Path.Combine(DataRoot,"logs"));
   // Log redirection is an engine option, so put it before the user-argument separator.
   args.InsertRange(0,new[]{"--log-file",Path.Combine(DataRoot,"logs","game.log")});
  }
  if(Environment.GetEnvironmentVariable("RECOMPLAUNCHER_MODE")=="bigpicture"&&!args.Contains("--headless"))args.Insert(0,"--fullscreen");
  var info=Child(Path.Combine(Install,"runtime","DonkeyKongRuntime.exe"),args);info.EnvironmentVariables["DKONG_ASSETS_DIR"]=assets;info.RedirectStandardOutput=true;info.RedirectStandardError=true;
  using(var bridge=new AchievementBridge(DataRoot)){
   info.StandardOutputEncoding=Encoding.UTF8;info.StandardErrorEncoding=Encoding.UTF8;
   info.EnvironmentVariables["DKONG_ACH_BRIDGE"]=bridge.Enabled?"1":"0";
   using(var p=Process.Start(info)){
    var output=p.StandardOutput.ReadLineAsync();var error=p.StandardError.ReadLineAsync();
    bool outputDone=false,errorDone=false;var clock=Stopwatch.StartNew();long nextFrame=0;
    // Drain both streams through EOF on the SDK thread, even after the engine exits.
    // Async DataReceived callbacks can still be queued when the process signals termination.
    while(!outputDone||!errorDone||!p.HasExited){
     bool read=false;
     if(!outputDone&&output.IsCompleted){string line=output.GetAwaiter().GetResult();if(line==null)outputDone=true;else{if(!bridge.Read(line))Console.WriteLine(line);output=p.StandardOutput.ReadLineAsync();}read=true;}
     if(!errorDone&&error.IsCompleted){string line=error.GetAwaiter().GetResult();if(line==null)errorDone=true;else{Console.Error.WriteLine(line);error=p.StandardError.ReadLineAsync();}read=true;}
     if(clock.ElapsedMilliseconds>=nextFrame){bridge.Frame();nextFrame=clock.ElapsedMilliseconds+16;}
     if(!read){var pending=new List<System.Threading.Tasks.Task>();if(!outputDone)pending.Add(output);if(!errorDone)pending.Add(error);if(pending.Count>0)System.Threading.Tasks.Task.WaitAny(pending.ToArray(),16);else p.WaitForExit(16);}
    }
    p.WaitForExit();bridge.Frame();return p.ExitCode;
   }
  }
 }
}
