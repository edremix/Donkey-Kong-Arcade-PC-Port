using System;using System.IO;using System.IO.Compression;using System.Linq;using System.Reflection;using System.Security.Cryptography;using System.Web.Script.Serialization;using System.Collections.Generic;
public static class RomArchive {
 public static void Validate(string rom,string output){
  Dictionary<string,Chip> manifest;using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("rom-manifest.json"))using(var r=new StreamReader(s))manifest=new JavaScriptSerializer().Deserialize<Dictionary<string,Chip>>(r.ReadToEnd());
  using(var zip=ZipFile.OpenRead(rom))foreach(var pair in manifest){var matches=zip.Entries.Where(e=>String.Equals(e.Name,pair.Key,StringComparison.OrdinalIgnoreCase)).ToArray();if(matches.Length!=1||matches[0].Length!=pair.Value.length)throw new Exception("Unsupported ROM set: missing or invalid "+pair.Key+". This installer requires the supported US dkong set.");byte[] data;using(var s=matches[0].Open())using(var mem=new MemoryStream()){s.CopyTo(mem);data=mem.ToArray();}string hash;using(var sha=SHA256.Create())hash=BitConverter.ToString(sha.ComputeHash(data)).Replace("-","").ToLowerInvariant();if(hash!=pair.Value.sha256)throw new Exception("Unsupported or damaged ROM chip: "+pair.Key);if(output!=null)File.WriteAllBytes(Path.Combine(output,pair.Key),data);}
 }
 public class Chip {public int length {get;set;} public string sha256 {get;set;}}
}
