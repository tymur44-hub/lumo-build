// Authorization from server-resolved account role, never from browser-supplied role.
export function allowedPortalRoute(role:string,path:string,method:string):boolean {
  const p=path.split('/').slice(1);
  if(p[0]!=='api'||p[1]!=='velo'||p.some(x=>!x))return false;
  const [area,key,action,...extra]=p.slice(2);
  if((area==='account'||area==='session'||area==='zones')&&!key)return method==='GET';
  if(area==='profile'&&!key)return role!=='admin'&&(method==='GET'||method==='POST');
  if(role==='restaurant')return area==='restaurant'&&!action&&!extra.length&&((key==='dashboard'&&method==='GET')||(key==='update'&&method==='POST'));
  if(role==='customer'){
    if(area!=='orders'||extra.length)return false;
    if(!key)return method==='GET'||method==='POST';
    if(!action)return method==='GET';
    if(action==='messages')return method==='GET'||method==='POST';
    return method==='POST'&&['finish','review','cancel'].includes(action);
  }
  if(role==='courier'){
    if(area==='courier'&&!action){if(key==='dashboard')return method==='GET';return method==='POST'&&['register-demo','online','accept','decline','advance','location','route'].includes(key);}
    return area==='orders'&&!!key&&!extra.length&&(!action&&method==='GET'||action==='messages'&&(method==='GET'||method==='POST'));
  }
  if(role==='admin'){
    if(area==='restaurant'&&!action)return key==='dashboard'&&method==='GET'||key==='update'&&method==='POST';
    if(area==='admin'&&!extra.length){
      if(key==='dashboard'&&!action)return method==='GET';
      if((key==='zones'||key==='courier'||key==='restaurant-staff')&&!action)return method==='POST';
      if(key==='applications'&&!!action)return method==='GET'||method==='POST';
    }
    if(area!=='orders'||!key||extra.length)return false;
    if(!action)return method==='GET';
    if(action==='messages')return method==='GET'||method==='POST';
    return method==='POST'&&['stage','assign','cancel'].includes(action);
  }
  return false;
}

