import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {createHash} from "node:crypto";
import {join} from "node:path";
import {chromium} from "playwright";
const [base,dir]=process.argv.slice(2);
const data=JSON.parse(readFileSync(join(dir,"native-bezier.json"),"utf8"));
assert.equal(Object.keys(data.records).length,12);assert.equal(data.evidence.samples,6156);assert.equal(data.evidence.vertices,197);
const zip=readFileSync(join(dir,"bezier-source.zip"));assert.equal(createHash("sha256").update(zip).digest("hex"),data.evidence.sourceSha256);
const receipt=readFileSync(join(dir,"bezier-receipt.txt"));
const browser=await chromium.launch({headless:true});
try {
 for(const viewport of [{width:1280,height:800},{width:390,height:844}]){
  const page=await browser.newPage({viewport});const errors=[];page.on("pageerror",e=>errors.push(String(e)));
  await page.goto(base);await page.getByRole("link",{name:"Inspect verified ActionScript Bézier fixtures",exact:true}).click();
  await page.locator("#native-case").waitFor({state:"visible"});await page.getByText("Verified native record",{exact:false}).waitFor();
  const check=async(i,t)=>{
   const row=data.records[i+"/"+t];
   for(const [id,value] of Object.entries({"native-segments":row.segments,"native-deviation":row.deviation,"native-lower":row.lower,"native-upper":row.upper,"native-gap":row.upper-row.lower,"native-length-segments":row.lengthSegments})){
    assert.equal(await page.locator("#"+id).textContent(),String(value));
   }
   assert.equal(await page.locator("#native-receipt").textContent(),row.receipt);
   assert.equal(await page.locator("#native-polyline").getAttribute("points"),row.points.map(p=>p.join(",")).join(" "));
   assert.equal(await page.locator("#native-vertex-group circle").count(),row.points.length);
   assert.equal(await page.locator("#native-title").textContent(),data.cases[i].name);
  };
  for(let i=0;i<4;i++){await page.locator("#native-case").selectOption(String(i));for(const t of ["0.25","0.05","0.01"]){await page.locator("#native-tolerance").selectOption(t);await check(i,t)}}
  await page.locator("#native-show-controls").uncheck();assert.equal(await page.locator("#native-control-line").evaluate(e=>getComputedStyle(e).display),"none");
  await page.locator("#native-show-vertices").uncheck();assert.equal(await page.locator("#native-vertex-group").evaluate(e=>getComputedStyle(e).display),"none");
  await page.getByRole("button",{name:"Reset native fixture",exact:true}).click();await check(2,"0.05");assert.equal(await page.locator("#native-show-controls").isChecked(),true);assert.equal(await page.locator("#native-show-vertices").isChecked(),true);
  for(const [file,expected] of [["bezier-source.zip",zip],["bezier-receipt.txt",receipt]]){const response=await page.request.get(new URL(file,base).href);assert.equal(response.ok(),true);assert.deepEqual(await response.body(),expected)}
  assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+2),true);
  assert.deepEqual(errors,[]);await page.close();
 }
 const unavailable=await browser.newPage();await unavailable.route("**/native-bezier.json",route=>route.abort());await unavailable.goto(new URL("native-bezier.html",base).href);await unavailable.getByText("Native capture unavailable. No bounds shown.",{exact:true}).waitFor();assert.equal(await unavailable.locator("#native-case").isEnabled(),false);assert.equal(await unavailable.locator("#native-lower").textContent(),"—");await unavailable.close();
}finally{await browser.close()}
console.log("Native 12 fixture/tolerance combinations, 197 vertices, exact receipt/source asset and desktop/mobile/reset/unavailable verified.");
