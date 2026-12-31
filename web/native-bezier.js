const $=id=>document.getElementById(id);
const svgNS="http://www.w3.org/2000/svg";
const controls=["native-case","native-tolerance","native-reset","native-show-controls","native-show-vertices"];
let data=null;
const pointString=points=>points.map(p=>p.join(",")).join(" ");
function render(){
 if(!data)return;
 const i=Number($("native-case").value),tol=$("native-tolerance").value;
 const fixture=data.cases[i], row=data.records[i+"/"+tol];
 if(!row)throw Error("Native fixture missing");
 $("native-title").textContent=fixture.name;
 $("native-status").textContent="Verified native record "+(i+1)+" of "+data.cases.length+" · tolerance "+tol;
 for(const [id,value] of Object.entries({"native-segments":row.segments,"native-deviation":row.deviation,"native-lower":row.lower,"native-upper":row.upper,"native-gap":row.upper-row.lower,"native-length-segments":row.lengthSegments})){
   $(id).textContent=String(value);
 }
 const cp=fixture.controls, points=[...cp,...row.points];
 const minX=Math.min(...points.map(p=>p[0])),maxX=Math.max(...points.map(p=>p[0]));const minY=Math.min(...points.map(p=>p[1])),maxY=Math.max(...points.map(p=>p[1]));
 const span=Math.max(1,maxX-minX,maxY-minY),pad=span*.12;
 $("native-plot").setAttribute("viewBox",[minX-pad,minY-pad,maxX-minX+2*pad,maxY-minY+2*pad].join(" "));
 $("native-reference").setAttribute("d","M "+cp[0].join(" ")+" "+(cp.length===3?"Q ":"C ")+cp.slice(1).map(p=>p.join(" ")).join(" "));
 $("native-control-line").setAttribute("points",pointString(cp));
 $("native-polyline").setAttribute("points",pointString(row.points));
 $("native-vertex-group").replaceChildren(...row.points.map(([x,y])=>{const c=document.createElementNS(svgNS,"circle");c.setAttribute("class","native-point");c.setAttribute("cx",String(x));c.setAttribute("cy",String(y));c.setAttribute("r",String(span*.012));return c;}));
 $("native-control-line").style.display=$("native-show-controls").checked?"":"none";
 $("native-vertex-group").style.display=$("native-show-vertices").checked?"":"none";
 $("native-receipt").textContent=row.receipt;
 $("native-evidence").textContent=data.evidence.cases+" verified fixtures · "+data.evidence.samples+" independent samples · "+data.evidence.vertices+" native vertices";
 $("native-source").textContent="Source "+data.source+" · kit SHA-256 "+data.evidence.sourceSha256;
}
for(const id of ["native-case","native-tolerance","native-show-controls","native-show-vertices"])$(id).addEventListener("change",render);
$("native-reset").addEventListener("click",()=>{$("native-case").value="2";$("native-tolerance").value="0.05";$("native-show-controls").checked=true;$("native-show-vertices").checked=true;render()});
fetch("native-bezier.json").then(r=>{if(!r.ok)throw Error("Native capture unavailable");return r.json()}).then(x=>{
 if(Object.keys(x.records).length!==12||x.evidence.cases!==12||x.cases.length!==4)throw Error("Incomplete native capture");
 data=x;render();for(const id of controls)$(id).disabled=false;$("native-raw-link").hidden=false;$("native-kit-link").hidden=false;
}).catch(()=>{
 data=null;for(const id of controls)$(id).disabled=true;
 for(const id of ["native-segments","native-deviation","native-lower","native-upper","native-gap","native-length-segments"])$(id).textContent="—";
 $("native-reference").removeAttribute("d");$("native-polyline").removeAttribute("points");$("native-control-line").removeAttribute("points");$("native-vertex-group").replaceChildren();
 $("native-receipt").textContent="No record loaded.";$("native-evidence").textContent="";$("native-source").textContent="";
 $("native-raw-link").hidden=true;$("native-kit-link").hidden=true;
 $("native-status").textContent="Native capture unavailable. No bounds shown.";
});
