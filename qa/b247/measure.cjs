// Read screenshots only. Coordinates measured on the shipped 540-unit canvas.
const fs=require('node:fs'),z=require('node:zlib');
const b=fs.readFileSync(0), chunks=[];
const w=b.readUInt32BE(16),h=b.readUInt32BE(20),c=({2:3,6:4})[b[25]];
if (!c||b[24]!=8||b[28]!=0)throw Error('PNG format');
for(let i=8;i<b.length;){
 const n=b.readUInt32BE(i);
 if(b.toString('ascii',i+4,i+8)=='IDAT')chunks.push(b.subarray(i+8,i+8+n));
 i+=12+n;
}
const raw=z.inflateSync(Buffer.concat(chunks)),stride=w*c+1;
if(raw.length!==h*stride)throw Error('PNG rows');
for(let y=0;y<h;y++){
 const k=y*stride,f=raw[k];
 for(let j=1;j<stride;j++){
  const i=k+j, a=j>c?raw[i-c]:0,t=y?raw[i-stride]:0,l=j>c&&y?raw[i-stride-c]:0;
  if(f==1)raw[i]+=a;
  if(f==2)raw[i]+=t;
  if(f==3)raw[i]+=(a+t)>>1;
  if(f==4){
   const p=a+t-l,da=Math.abs(p-a),dt=Math.abs(p-t),dl=Math.abs(p-l);
   raw[i]+=da<=dt&&da<=dl?a:dt<=dl?t:l;
  }
 }
}
const red=(r,g,b)=>r>185&&g<108&&b<100;
const cyan=(r,g,b)=>r<85&&g>120&&b>115&&Math.abs(g-b)<40;
const yellow=(r,g,b)=>r>222&&g>165&&g<233&&b<94;
const white=(r,g,b)=>r>224&&g>224&&b>224;
const paper=(r,g,b)=>r>=240&&g>=204&&b>=188&&b<=236&&r-b>18;
const plum=(r,g,b)=>r>=88&&r<155&&g<90&&b>105&&b<180;
const k=h/540,U=w/k;
function box(color,x0,y0,x1,y1,mask=false){
 let count=0,bits='';
 for(let y=Math.max(0,Math.round(k*y0));y<Math.min(h,Math.round(k*y1));y++)
  for(let x=Math.max(0,Math.round(k*x0));x<Math.min(w,Math.round(k*x1));x++){
   let i=y*stride+1+x*c,hit=color(raw[i],raw[i+1],raw[i+2]);
   if(hit)count++;
   if(mask)bits+=hit?'1':'0';
  }
 return mask?bits:Math.round(count/(k*k));
}
const stats={new:box(red,160,375,345,435),cont:box(cyan,257,374,430,441),
 backup:box(cyan,602,375,790,434), start:box(red,382,361,686,465),
 paper:box(paper,U/2-245,160,U/2+245,365),pause:box(cyan,387,288,788,370),
 stick:box(yellow,150,360,190,400),use:box(yellow,U-193,350,U-51,487),
 first:box(paper,16,13,156,69),second:box(paper,230,13,313,69),
 third:box(paper,19,121,148,159),fourth:box(paper,19,195,147,229),
 heavy:box((r,g,b)=>r>=108&&r>2.5*g&&r>2.7*b&&g<104&&b<95,U-310,405,U-207,509),hint:box(yellow,U/2-300,493,U/2+300,536),
 prompt:box(plum,460,311,708,377),
 clock:box(white,U-105,12,U-10,59,true),score:box(yellow,U-290,57,U-10,91,true),
 upright:box(yellow,0,0,U,220)
};
console.log(JSON.stringify(stats));
