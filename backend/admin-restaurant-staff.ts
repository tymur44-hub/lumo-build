// Mount inside Velo's existing authenticated admin cabinet, using its same-origin authenticated request helper.
// No credentials are persisted or put into URLs. Never mount on a third-party origin.
type AdminRequest=(path:string,body?:Record<string,unknown>)=>Promise<unknown>;
type Restaurant={id:number;name:string};
export function mountRestaurantStaff(container:HTMLElement,request:AdminRequest,restaurants:Restaurant[]){
 const section=document.createElement("section");section.style.cssText="max-width:680px;background:var(--surface,#fff);color:var(--ink,#202422);padding:22px;border-radius:22px;border:1px solid #e8e4de;font:inherit";
 const title=document.createElement("h2");title.textContent="Доступы ресторанов";section.append(title);
 const note=document.createElement("p");note.textContent="Создайте отдельный рабочий аккаунт. Сотрудник увидит только заказы выбранного ресторана и города.";section.append(note);
 const form=document.createElement("form");form.style.cssText="display:grid;gap:12px";
 function field(label:string,node:HTMLInputElement|HTMLSelectElement){const l=document.createElement("label");l.style.cssText="display:grid;gap:7px;font-size:14px;font-weight:600";l.append(label,node);node.style.cssText="width:100%;box-sizing:border-box;padding:12px;border:1px solid #ddd;border-radius:12px;font:inherit;background:transparent;color:inherit";form.append(l)}
 const email=document.createElement("input");email.type="email";email.required=true;email.autocomplete="off";field("Почта сотрудника",email);
 const password=document.createElement("input");password.type="password";password.required=true;password.minLength=12;password.maxLength=72;password.autocomplete="new-password";field("Временный пароль (от 12 символов)",password);
 const city=document.createElement("select");for(const [id,name] of [["moscow","Москва"],["kazan","Казань"]]){const opt=document.createElement("option");opt.value=id;opt.textContent=name;city.append(opt)}field("Город",city);
 const restaurant=document.createElement("select");for(const r of restaurants){const opt=document.createElement("option");opt.value=String(r.id);opt.textContent=r.name;restaurant.append(opt)}field("Ресторан",restaurant);
 const button=document.createElement("button");button.type="submit";button.textContent="Создать доступ";button.style.cssText="background:#ff531c;color:#fff;padding:14px;border:0;border-radius:14px;font:inherit;font-weight:700;cursor:pointer";form.append(button);
 const status=document.createElement("p");status.setAttribute("role","status");section.append(form,status);container.append(section);
 form.addEventListener("submit",async e=>{e.preventDefault();button.disabled=true;status.textContent="Создаём доступ…";try{
 await request("admin/restaurant-staff",{email:email.value.trim(),password:password.value,city:city.value,restaurant:Number(restaurant.value)});
 status.textContent="Доступ создан. Передайте сотруднику логин и пароль безопасным способом.";email.value="";password.value="";
 }catch{status.textContent="Не удалось создать доступ. Проверьте данные и права администратора.";}finally{button.disabled=false;}});
 return ()=>section.remove();
}
