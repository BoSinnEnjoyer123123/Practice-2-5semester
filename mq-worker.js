'use strict';
class Broker {
  constructor(publish, now=()=>Date.now(), schedule=(fn,ms)=>setTimeout(fn,ms), cancel=id=>clearTimeout(id)) {
    this.publish=publish; this.now=now; this.schedule=schedule; this.cancel=cancel;
    this.jobs=[]; this.pending=[]; this.active=new Map(); this.log=[]; this.startedAt=null; this.finishedAt=null; this.limit=0; this.delayMs=0; this.epoch=0;
  }
  emit(){this.publish({jobs:this.jobs.map(j=>({...j})),active:[...this.active.keys()],limit:this.limit,delayMs:this.delayMs,startedAt:this.startedAt,finishedAt:this.finishedAt,log:this.log.slice(0,12)});}
  record(message){this.log.unshift({at:this.now(),message}); this.log=this.log.slice(0,12);}
  reset(emit=true){this.epoch++; for(const slot of this.active.values())this.cancel(slot.timer); this.active.clear();this.jobs=[];this.pending=[];this.log=[];this.startedAt=null;this.finishedAt=null;this.limit=0;this.delayMs=0;if(emit)this.emit();}
  start(messages,limit,delayMs){
    if(!Array.isArray(messages)||messages.length<1||messages.length>100||!Number.isInteger(limit)||limit<1||limit>20||![6000,60000].includes(delayMs))throw Error('Некорректные параметры');
    this.reset(false); this.limit=limit;this.delayMs=delayMs;this.startedAt=this.now();
    this.jobs=messages.map((m,i)=>({id:i+1,user:String(m.user),message:String(m.message),status:'queued',queuedAt:this.startedAt,startedAt:null,endedAt:null,worker:null}));
    this.pending=this.jobs.slice();this.record('Получено '+this.jobs.length+' сообщений от имитируемых пользователей');this.pump();this.emit();
  }
  pump(){
    for(let worker=1;worker<=this.limit&&this.pending.length;worker++){
      if(this.active.has(worker))continue;
      const job=this.pending.shift(), epoch=this.epoch;
      job.status='processing';job.startedAt=this.now();job.worker=worker;
      const timer=this.schedule(()=>{if(epoch!==this.epoch)return;this.active.delete(worker);job.status='done';job.endedAt=this.now();this.record('ACK · сообщение №'+job.id+' · обработчик '+worker);this.pump();if(!this.pending.length&&!this.active.size){this.finishedAt=this.now();this.record('Очередь полностью обработана');}this.emit();},this.delayMs);
      this.active.set(worker,{timer,job});
    }
  }
}
const broker=new Broker(state=>self.postMessage({type:'state',state}));
self.onmessage=({data})=>{try{if(data.type==='start')broker.start(data.messages,data.limit,data.delayMs);else if(data.type==='reset')broker.reset();}catch(e){self.postMessage({type:'error',message:e.message});}};
