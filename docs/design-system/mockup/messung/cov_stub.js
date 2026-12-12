const chain=(t,kind)=>{let single=false;const p=new Proxy(function(){}, {get(_,k){if(k==='then')return (res,rej)=>{const D=(window.__db||{});let v=kind==='rpc'?(window.__rpc||{})[t]:D[t];if(v===undefined)v=(kind!=='rpc'&&t==='teams')?[{recommended_squad_size:16,id:'x',name:'U12'}]:[];if(single)v=Array.isArray(v)?(v[0]||null):v;return Promise.resolve({data:v,error:null}).then(res,rej)};if(k==='single'||k==='maybeSingle')single=true;return ()=>p;},apply(){return p;}});return p;};
export function createClient(){
  return {
    auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
    from:(t)=>chain(t,'from'),
    rpc:(n)=>chain(n,'rpc'),
    storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
    functions:{invoke:async(name,opts)=>window.__invoke?window.__invoke(name,opts):({data:null,error:{message:'stub'}})},
    channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}
  };
}
