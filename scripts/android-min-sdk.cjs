// Patch only the integer minSdkVersion in a compiled Android binary XML manifest.
// The stock non-Gradle Godot template rejects SDK overrides; signing happens afterwards.
const fs=require('fs');const file=process.argv[2];let b=fs.readFileSync(file),strings=[],changed=0,poolAt=0,poolSize=0,poolHeader=0,poolFlags=0;
if(b.readUInt16LE(0)!==3||b.readUInt32LE(4)!==b.length)throw Error('Not Android binary XML');
for(let at=8;at<b.length;){
 const type=b.readUInt16LE(at),header=b.readUInt16LE(at+2),size=b.readUInt32LE(at+4);
 if(size<header||at+size>b.length)throw Error('Invalid XML chunk');
 if(type===1){
  if(b.readUInt32LE(at+12)!==0)throw Error('Unexpected styled manifest strings');poolAt=at;poolSize=size;poolHeader=header;poolFlags=b.readUInt32LE(at+16);
  const count=b.readUInt32LE(at+8),utf8=(b.readUInt32LE(at+16)&256)!==0,start=at+b.readUInt32LE(at+20);
  for(let i=0;i<count;i++){
   let p=start+b.readUInt32LE(at+header+i*4);
   if(utf8){const length=()=>{let n=b[p++];return n&128?((n&127)<<8)|b[p++]:n;};length();let n=length();strings.push(b.toString('utf8',p,p+n));}
   else{let n=b.readUInt16LE(p);p+=2;if(n&32768){n=((n&32767)<<16)|b.readUInt16LE(p);p+=2;}strings.push(b.toString('utf16le',p,p+n*2));}
  }
 }
 if(type===0x102&&strings[b.readUInt32LE(at+20)]==='uses-sdk'){
  const first=at+16+b.readUInt16LE(at+24),stride=b.readUInt16LE(at+26),count=b.readUInt16LE(at+28);
  for(let i=0;i<count;i++){const p=first+i*stride;if(strings[b.readUInt32LE(p+4)]==='minSdkVersion'){
   if(![0x10,0x11].includes(b[p+15]))throw Error('minSdkVersion is not an integer');b.writeUInt32LE(29,p+16);changed++;
  }}
 }
 at+=size;
}
if(changed!==1)throw Error('Expected exactly one minSdkVersion attribute');
const activity=strings.indexOf('com.godot.game.GodotApp');if(activity<0)throw Error('Expected stock Godot activity');strings[activity]='org.edremix.dkong.MobileActivity';
const utf8=(poolFlags&256)!==0,offsets=[],parts=[];let length=0;
function len8(n){return n<128?Buffer.from([n]):Buffer.from([128|(n>>8),n&255]);}
function len16(n){const p=Buffer.alloc(n<32768?2:4);if(n<32768)p.writeUInt16LE(n);else{p.writeUInt16LE(32768|(n>>>16));p.writeUInt16LE(n&65535,2);}return p;}
for(const text of strings){const bytes=Buffer.from(text,utf8?'utf8':'utf16le');const part=Buffer.concat(utf8?[len8(text.length),len8(bytes.length),bytes,Buffer.from([0])]:[len16(text.length),bytes,Buffer.from([0,0])]);offsets.push(length);parts.push(part);length+=part.length;}
const start=poolHeader+strings.length*4,total=(start+length+3)&~3,pool=Buffer.alloc(total);b.copy(pool,0,poolAt,poolAt+poolHeader);pool.writeUInt32LE(total,4);pool.writeUInt32LE(poolFlags&~1,16);pool.writeUInt32LE(start,20);pool.writeUInt32LE(0,24);
offsets.forEach((value,i)=>pool.writeUInt32LE(value,poolHeader+i*4));Buffer.concat(parts).copy(pool,start);
b=Buffer.concat([b.subarray(0,poolAt),pool,b.subarray(poolAt+poolSize)]);b.writeUInt32LE(b.length,4);fs.writeFileSync(file,b);
