// Resizes the church-supplied logo without changing its design.
const sharp=require('sharp');
const fs=require('node:fs');
const path=require('node:path');
const logo='assets/logo.png';
async function icon(target,size){
  const pad=Math.round(size*.18);
  await sharp(logo).resize(size-pad*2,size-pad*2,{fit:'contain',background:'#f9f4ef'})
    .extend({top:pad,bottom:pad,left:pad,right:pad,background:'#f9f4ef'})
    .resize(size,size).flatten({background:'#f9f4ef'}).png().toFile(target);
}
(async()=>{
 for(const [density,size] of Object.entries({mdpi:48,hdpi:72,xhdpi:96,xxhdpi:144,xxxhdpi:192}))
  await icon(`android/app/src/main/res/mipmap-${density}/ic_launcher.png`,size);
 const dir='ios/Runner/Assets.xcassets/AppIcon.appiconset';
 const contents=JSON.parse(fs.readFileSync(path.join(dir,'Contents.json')));
 for(const item of contents.images){const size=Math.round(parseFloat(item.size)*parseFloat(item.scale));await icon(path.join(dir,item.filename),size);}
 for(const name of ['Icon-192.png','Icon-maskable-192.png']) await icon(`web/icons/${name}`,192);
 for(const name of ['Icon-512.png','Icon-maskable-512.png']) await icon(`web/icons/${name}`,512);
 await icon('web/favicon.png',32);
 console.log('Branded iOS, Android, and web icons generated.');
})().catch(e=>{console.error(e);process.exitCode=1;});
