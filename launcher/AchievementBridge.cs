using System;using System.IO;using System.Runtime.InteropServices;using System.Web.Script.Serialization;using System.Collections.Generic;
// The official C SDK owns RecompLauncher's channel, queue/reconnect and test mode.
// Godot emits only compact event messages on redirected stdout; there are no account/server calls.
public sealed class AchievementBridge:IDisposable {
 const string Dll="RecompAchievements.dll";
 [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]static extern IntPtr LoadLibraryEx(string path,IntPtr file,uint flags);
 [DllImport("kernel32.dll")]static extern bool FreeLibrary(IntPtr module);
 IntPtr module;string errorLog;bool errorReported;
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_set_info(string game,string version);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern int rl_ach_init(string console,IntPtr read,IntPtr user);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_frame();
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_event(string name);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_save_loaded();
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_casual(string reason);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_lboard(uint id,int value);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_presence(string text);
 [DllImport(Dll,CallingConvention=CallingConvention.Cdecl)]static extern void rl_ach_shutdown();
 readonly object gate=new object();readonly JavaScriptSerializer json=new JavaScriptSerializer();
 public bool Enabled{get;private set;}
 public AchievementBridge(string data){
  string session=Environment.GetEnvironmentVariable("RL_SESSION"),test=Environment.GetEnvironmentVariable("RL_ACH_TEST");
  if(String.IsNullOrEmpty(session)&&(String.IsNullOrEmpty(test)||test=="0"))return;
  string logs=Path.Combine(data,"logs");Directory.CreateDirectory(logs);errorLog=Path.Combine(logs,"achievements-error.log");
  Environment.SetEnvironmentVariable("RL_ACH_TEST_LOG",Path.Combine(logs,"recomp-achievements-test.log"));
  module=LoadLibraryEx(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"runtime","RecompAchievements.dll"),IntPtr.Zero,0x1100);
  if(module==IntPtr.Zero)throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(),"Cannot load the shipped Recomp Achievements SDK");
  rl_ach_set_info("","1.1.0"); // No invented catalog id: RecompLauncher supplies the session's identity.
  rl_ach_init("",IntPtr.Zero,IntPtr.Zero);Enabled=true;
 }
 public void Frame(){lock(gate){if(Enabled)rl_ach_frame();}}
 public bool Read(string line){
  if(line==null||!line.StartsWith("DKACH:",StringComparison.Ordinal))return false;
  if(!Enabled)return true;
  lock(gate){
   try{var m=json.Deserialize<Dictionary<string,object>>(line.Substring(6));string t=(string)m["t"];
    switch(t){
     case "event":rl_ach_event((string)m["name"]);break;
     case "casual":rl_ach_casual((string)m["reason"]);break;
     case "save_loaded":rl_ach_save_loaded();break;
     case "lboard":rl_ach_lboard(Convert.ToUInt32(m["id"]),Convert.ToInt32(m["value"]));break;
     case "presence":rl_ach_presence((string)m["text"]);break;
     default:throw new Exception("Unknown achievement message: "+t);
    }
   }catch(Exception e){Console.Error.WriteLine("Achievement event rejected: "+e.Message);if(!errorReported){errorReported=true;File.WriteAllText(errorLog,e.ToString());}rl_ach_casual("bridge_error");}
  }return true;
 }
 public void Dispose(){lock(gate){if(Enabled){rl_ach_shutdown();Enabled=false;if(module!=IntPtr.Zero){FreeLibrary(module);module=IntPtr.Zero;}}}}
}
