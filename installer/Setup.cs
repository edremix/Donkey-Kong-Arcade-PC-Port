using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Collections.Generic;
using System.Diagnostics;
using System.Reflection;
using System.Security.Cryptography;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using System.Drawing;
using Microsoft.Win32;
using System.Threading.Tasks;

class Setup {
#if WITH_ROM
 public const bool WithRom=true;
#else
 public const bool WithRom=false;
#endif
 public const string Product="Donkey Kong Arcade PC-Port by edremix";
 public const string RegKey=@"Software\Microsoft\Windows\CurrentVersion\Uninstall\edremix.DonkeyKongArcade";
 static string[] Args;
 static bool TestMode;
 static string LogPath;
 static string Value(string name) { string prefix="/"+name+"=";var item=Args.FirstOrDefault(a=>a.StartsWith(prefix,StringComparison.OrdinalIgnoreCase));return item==null?null:item.Substring(prefix.Length); }
 static void Log(string s) { if(!String.IsNullOrEmpty(LogPath))File.AppendAllText(LogPath,s+Environment.NewLine); }
 [STAThread] static int Main(string[] args) {
  Args=args;TestMode=args.Contains("/testmode");LogPath=Value("log");
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
  string dest=Value("dir")??Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","edremix","Donkey Kong Arcade");
  if(args.Contains("/silent")){try{Install(dest,Value("rom"),!args.Contains("/nodesktop"),Log);return 0;}catch(Exception e){Log("ERROR: "+e.Message);Console.Error.WriteLine(e.Message);return 1;}}
  if(Value("render")!=null){using(var f=new Wizard(dest,Value("rom"))){f.ShowInTaskbar=false;f.Opacity=0;f.Show();Application.DoEvents();using(var bitmap=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(bitmap,new Rectangle(0,0,f.Width,f.Height));bitmap.Save(Value("render"));}}return 0;}
  Application.Run(new Wizard(dest,Value("rom")));return 0;
 }
 public static void Install(string target,string rom,bool desktop,Action<string> status) {
  target=Path.GetFullPath(target).TrimEnd(Path.DirectorySeparatorChar);
  if(target==Path.GetPathRoot(target).TrimEnd(Path.DirectorySeparatorChar))throw new Exception("Choose an application folder, not a drive root.");
  if(Directory.Exists(target) && Directory.GetFileSystemEntries(target).Length>0 && !File.Exists(Path.Combine(target,"installed-files.txt")))throw new Exception("Choose an empty folder or an existing installation created by this installer.");
  if(!WithRom){if(String.IsNullOrEmpty(rom)||!File.Exists(rom))throw new Exception("Select your supported dkong.zip ROM archive.");ValidateRom(rom,null);}
  string parent=Path.GetDirectoryName(target);Directory.CreateDirectory(parent);
  string staging=Path.Combine(parent,".dkong-stage-"+Guid.NewGuid().ToString("N"));string backup=staging+"-backup";
  Directory.CreateDirectory(staging);
  var copied=new List<string>();bool committed=false;
  try {
   status("Unpacking application files...");
   using(var input=Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))using(var zip=new ZipArchive(input,ZipArchiveMode.Read)){
    foreach(var e in zip.Entries){if(String.IsNullOrEmpty(e.Name))continue;string output=Inside(staging,e.FullName);Directory.CreateDirectory(Path.GetDirectoryName(output));e.ExtractToFile(output);}
   }
   if(WithRom){rom=Path.Combine(staging,"roms","dkong.zip");ValidateRom(rom,null);}
   else {
    status("Checking ROM and generating graphics, layouts and music...");
    string chips=Path.Combine(staging,".rom-import");Directory.CreateDirectory(chips);ValidateRom(rom,chips);
    Run(Path.Combine(staging,"tools","node.exe"),Quote(Path.Combine(staging,"tools","import-rom.cjs"))+" "+Quote(chips)+" "+Quote(staging),staging);
    Directory.CreateDirectory(Path.Combine(staging,"roms"));File.Copy(rom,Path.Combine(staging,"roms","dkong.zip"),true);
    Directory.Delete(chips,true);
    Directory.Delete(Path.Combine(staging,"tools"),true);
   }
   foreach(string required in new[]{"pixels.json","boards.json","music/barrels.wav","music/intro.wav"})if(!File.Exists(Inside(Path.Combine(staging,"assets"),required)))throw new Exception("Missing generated asset: "+required);
   status("Installing application and documentation...");
   Directory.CreateDirectory(target);Directory.CreateDirectory(backup);
   var files=Directory.GetFiles(staging,"*",SearchOption.AllDirectories).Select(f=>f.Substring(staging.Length+1)).ToList();
   files.Add("installed-files.txt");files.Add("install-variant.txt");
   var tracked=new List<string>(files);
   string previousManifest=Path.Combine(target,"installed-files.txt");
   if(File.Exists(previousManifest))foreach(string previous in File.ReadAllLines(previousManifest,Encoding.UTF8)){Inside(target,previous);if(!tracked.Contains(previous))tracked.Add(previous);}
   File.WriteAllLines(Path.Combine(staging,"installed-files.txt"),tracked,Encoding.UTF8);
   File.WriteAllText(Path.Combine(staging,"install-variant.txt"),WithRom?"WITH-ROM":"WITHOUT-ROM");
   foreach(string relative in files){string src=Inside(staging,relative),dst=Inside(target,relative),old=Inside(backup,relative);Directory.CreateDirectory(Path.GetDirectoryName(dst));if(File.Exists(dst)){Directory.CreateDirectory(Path.GetDirectoryName(old));File.Copy(dst,old,true);}copied.Add(relative);File.Copy(src,dst,true);}
   if(!TestMode) {
    using(var key=Registry.CurrentUser.CreateSubKey(RegKey)){
     key.SetValue("DisplayName",Product);key.SetValue("DisplayVersion","1.0.2");key.SetValue("Publisher","edremix");key.SetValue("InstallLocation",target);key.SetValue("DisplayIcon",Path.Combine(target,"DonkeyKong.exe"));key.SetValue("UninstallString",Quote(Path.Combine(target,"Uninstall.exe")));key.SetValue("QuietUninstallString",Quote(Path.Combine(target,"Uninstall.exe"))+" /silent");key.SetValue("NoModify",1);key.SetValue("NoRepair",1);
    }
    string menu=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"Donkey Kong Arcade by edremix");Directory.CreateDirectory(menu);
    Shortcut(Path.Combine(menu,"Donkey Kong Arcade.lnk"),Path.Combine(target,"DonkeyKong.exe"),target);
    Shortcut(Path.Combine(menu,"Installation guide.lnk"),Path.Combine(target,"docs","INSTALLATION.html"),target);
    Shortcut(Path.Combine(menu,"Setup guide.lnk"),Path.Combine(target,"docs","SETUP.html"),target);
    Shortcut(Path.Combine(menu,"Uninstall.lnk"),Path.Combine(target,"Uninstall.exe"),target);
    if(desktop)Shortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"Donkey Kong Arcade by edremix.lnk"),Path.Combine(target,"DonkeyKong.exe"),target);
   }
   committed=true;status("Installation complete.");
  } catch {
   foreach(string relative in copied.AsEnumerable().Reverse()) {string dst=Inside(target,relative),old=Inside(backup,relative);try{if(File.Exists(old))File.Copy(old,dst,true);else if(File.Exists(dst))File.Delete(dst);}catch{}}
   throw;
  } finally {try{Directory.Delete(staging,true);}catch{}try{if(Directory.Exists(backup))Directory.Delete(backup,true);}catch{}}
  if(committed)Log("SUCCESS: "+target);
 }
 public static string Inside(string root,string relative){string full=Path.GetFullPath(Path.Combine(root,relative.Replace('/',Path.DirectorySeparatorChar)));string prefix=Path.GetFullPath(root).TrimEnd(Path.DirectorySeparatorChar)+Path.DirectorySeparatorChar;if(!full.StartsWith(prefix,StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid archive path.");return full;}
 public static string Quote(string s){return "\""+s.Replace("\"","")+"\"";}
 static void Run(string exe,string args,string cwd){var p=new Process();p.StartInfo=new ProcessStartInfo(exe,args){WorkingDirectory=cwd,UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true};p.Start();var stdout=p.StandardOutput.ReadToEndAsync();var stderr=p.StandardError.ReadToEndAsync();if(!p.WaitForExit(120000)){p.Kill();throw new Exception("ROM conversion timed out.");}Task.WaitAll(stdout,stderr);if(p.ExitCode!=0)throw new Exception("ROM conversion failed: "+stderr.Result);}
 public static void ValidateRom(string rom,string output){
  Dictionary<string,Chip> manifest;using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("rom-manifest.json"))using(var r=new StreamReader(s))manifest=new JavaScriptSerializer().Deserialize<Dictionary<string,Chip>>(r.ReadToEnd());
  using(var zip=ZipFile.OpenRead(rom))foreach(var pair in manifest){var matches=zip.Entries.Where(e=>String.Equals(e.Name,pair.Key,StringComparison.OrdinalIgnoreCase)).ToArray();if(matches.Length!=1||matches[0].Length!=pair.Value.length)throw new Exception("Unsupported ROM set: missing or invalid "+pair.Key+". This installer requires the supported US dkong set.");byte[] data;using(var s=matches[0].Open())using(var mem=new MemoryStream()){s.CopyTo(mem);data=mem.ToArray();}string hash;using(var sha=SHA256.Create())hash=BitConverter.ToString(sha.ComputeHash(data)).Replace("-","").ToLowerInvariant();if(hash!=pair.Value.sha256)throw new Exception("Unsupported or damaged ROM chip: "+pair.Key);if(output!=null)File.WriteAllBytes(Path.Combine(output,pair.Key),data);}
 }
 public class Chip {public int length {get;set;} public string sha256 {get;set;}}
 static void Shortcut(string path,string target,string cwd){Type t=Type.GetTypeFromProgID("WScript.Shell");object shell=Activator.CreateInstance(t);object link=t.InvokeMember("CreateShortcut",BindingFlags.InvokeMethod,null,shell,new object[]{path});Type l=link.GetType();l.InvokeMember("TargetPath",BindingFlags.SetProperty,null,link,new object[]{target});l.InvokeMember("WorkingDirectory",BindingFlags.SetProperty,null,link,new object[]{cwd});l.InvokeMember("Save",BindingFlags.InvokeMethod,null,link,null);System.Runtime.InteropServices.Marshal.FinalReleaseComObject(link);System.Runtime.InteropServices.Marshal.FinalReleaseComObject(shell);}
 class Wizard:Form {
  TextBox folder=new TextBox(),rom=new TextBox();Button install=new Button();Label status=new Label();CheckBox desktop=new CheckBox();bool busy=false,finished=false;
  public Wizard(string dest,string selected){Text=Product+" - Setup 1.0.2";ClientSize=new Size(700,390);FormBorderStyle=FormBorderStyle.FixedDialog;MaximizeBox=false;StartPosition=FormStartPosition.CenterScreen;Font=new Font("Segoe UI",10);BackColor=Color.White;
   Controls.Add(new Label{Text=Product,Font=new Font("Segoe UI",17,FontStyle.Bold),Bounds=new Rectangle(24,20,660,36)});
   Controls.Add(new Label{Text=WithRom?"WITH ROM - all required game data is included.":"WITHOUT ROM - select your dkong.zip; game data is generated during installation.",Bounds=new Rectangle(24,66,650,42)});
   Controls.Add(new Label{Text="Install folder (current Windows user; no administrator rights needed)",Bounds=new Rectangle(24,116,640,25)});folder.Text=dest;folder.SetBounds(24,144,550,28);Controls.Add(folder);
   var browse=new Button{Text="Browse...",Bounds=new Rectangle(586,143,90,29)};browse.Click+=(s,e)=>{using(var d=new FolderBrowserDialog()){d.SelectedPath=folder.Text;if(d.ShowDialog()==DialogResult.OK)folder.Text=d.SelectedPath;}};Controls.Add(browse);
   if(!WithRom){Controls.Add(new Label{Text="ROM archive",Bounds=new Rectangle(24,186,150,24)});rom.Text=selected??"";rom.SetBounds(24,213,550,28);Controls.Add(rom);var pick=new Button{Text="Select ROM...",Bounds=new Rectangle(574,212,102,29)};pick.Click+=(s,e)=>{using(var d=new OpenFileDialog{Filter="Donkey Kong ROM archive (*.zip)|*.zip",Title="Select your dkong.zip"})if(d.ShowDialog()==DialogResult.OK)rom.Text=d.FileName;};Controls.Add(pick);}
   desktop.Text="Create a desktop shortcut";desktop.Checked=true;desktop.SetBounds(24,260,400,26);Controls.Add(desktop);status.SetBounds(24,297,650,42);Controls.Add(status);install.Text="Install";install.SetBounds(566,345,110,30);install.Click+=async(s,e)=>{if(finished){Close();return;}if(busy)return;busy=true;install.Enabled=false;folder.Enabled=rom.Enabled=desktop.Enabled=false;string target=folder.Text,source=rom.Text;bool shortcut=desktop.Checked;try{await Task.Run(()=>Install(target,source,shortcut,m=>{BeginInvoke((Action)(()=>status.Text=m));}));status.Text="Installed successfully. Use the Start menu shortcut to play or read the guides.";install.Text="Finish";install.Enabled=true;finished=true;busy=false;}catch(Exception ex){status.Text="Installation failed. Correct the selection and try again.";MessageBox.Show(ex.Message,"Setup",MessageBoxButtons.OK,MessageBoxIcon.Error);busy=false;install.Enabled=true;folder.Enabled=rom.Enabled=desktop.Enabled=true;}};Controls.Add(install);FormClosing+=(s,e)=>{if(busy)e.Cancel=true;};
  }
 }
}
