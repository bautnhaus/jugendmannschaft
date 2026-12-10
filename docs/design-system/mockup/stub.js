const chain=(result)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof result==='function'?result():result).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){
  return {
    auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
    from:(t)=>chain(()=>t==='teams'?{data:{recommended_squad_size:16,id:'x',name:'U12'},error:null}:{data:[],error:null}),
    rpc:()=>chain({data:[],error:null}),
    storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
    functions:{invoke:async(name,opts)=>window.__invoke?window.__invoke(name,opts):({data:null,error:{message:'stub'}})},
    channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}
  };
}
