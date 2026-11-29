using System;using System.IO;using System.Linq;using System.Text;using System.Diagnostics;using System.Windows.Forms;using Microsoft.Win32;
class RemoveGame {
 [STAThread] static int Main(string[] args){
 if(args.Length==3 && args[0]=="/cleanup"){
  try{Process.GetProcessById(Int32.Parse(args[2])).WaitForExit();}catch{}
  string folder=Path.GetFullPath(args[1]),original=Path.Combine(folder,"Uninstall.exe");
  try{if(File.Exists(original)&&File.ReadAllBytes(original).SequenceEqual(File.ReadAllBytes(Application.ExecutablePath)))File.Delete(original);if(Directory.Exists(folder)&&Directory.GetFileSystemEntries(folder).Length==0)Directory.Delete(folder);}catch{}
  return 0;
 }
 string root=AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);bool test=args.Contains("/testmode");Application.EnableVisualStyles();
 if(!args.Contains("/silent") && MessageBox.Show("Uninstall Donkey Kong Arcade PC-Port by edremix?\nSaved games and user settings will be kept.","Uninstall",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return 0;
 try {
 string exe=Path.Combine(root,"DonkeyKong.exe");if(File.Exists(exe))using(var file=File.Open(exe,FileMode.Open,FileAccess.ReadWrite,FileShare.None)){}
 string manifest=Path.Combine(root,"installed-files.txt");if(!File.Exists(manifest))throw new Exception("Installation manifest is missing; no files were removed.");
 string own=Path.GetFullPath(Application.ExecutablePath);var paths=File.ReadAllLines(manifest,Encoding.UTF8).Select(p=>Path.GetFullPath(Path.Combine(root,p))).ToArray();foreach(var path in paths)if(!path.StartsWith(root+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid installation manifest.");
 foreach(var path in paths)if(!String.Equals(path,own,StringComparison.OrdinalIgnoreCase)&&File.Exists(path))File.Delete(path);
 if(!test){using(var k=Registry.CurrentUser.OpenSubKey(Setup.RegKey)){if(k!=null && String.Equals((string)k.GetValue("InstallLocation"),root,StringComparison.OrdinalIgnoreCase)){k.Close();Registry.CurrentUser.DeleteSubKeyTree(Setup.RegKey,false);}}
 string menu=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"Donkey Kong Arcade by edremix");foreach(var name in new[]{"Donkey Kong Arcade.lnk","Installation guide.lnk","Setup guide.lnk","Uninstall.lnk"}){string f=Path.Combine(menu,name);if(File.Exists(f))File.Delete(f);}if(Directory.Exists(menu)&&Directory.GetFileSystemEntries(menu).Length==0)Directory.Delete(menu);string desktop=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"Donkey Kong Arcade by edremix.lnk");if(File.Exists(desktop))File.Delete(desktop);}
 foreach(var dir in Directory.GetDirectories(root,"*",SearchOption.AllDirectories).OrderByDescending(p=>p.Length))if(Directory.GetFileSystemEntries(dir).Length==0)Directory.Delete(dir);
 string helper=Path.Combine(Path.GetTempPath(),"edremix-uninstall-"+Guid.NewGuid().ToString("N")+".exe");File.Copy(own,helper);
 Process.Start(new ProcessStartInfo(helper,"/cleanup "+Setup.Quote(root)+" "+Process.GetCurrentProcess().Id){UseShellExecute=false,CreateNoWindow=true});return 0;
 }catch(Exception e){if(!args.Contains("/silent"))MessageBox.Show("Close the game and try again.\n"+e.Message,"Uninstall failed");return 1;}
 }
}
