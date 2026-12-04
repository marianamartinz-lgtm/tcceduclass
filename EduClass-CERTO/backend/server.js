const express=require('express');
const cors=require('cors');
const app=express();
app.use(cors()); app.use(express.json({limit:'1mb'}));
app.get('/health',(_,res)=>res.json({ok:true,service:'EduClass API'}));
app.post('/sync', (req,res)=>res.status(202).json({accepted:true,receivedAt:new Date().toISOString(),message:'Estrutura de sincronização preparada; o SQLite local continua sendo a fonte principal offline-first.'}));
app.listen(process.env.PORT||3000,()=>console.log(`EduClass API em http://localhost:${process.env.PORT||3000}`));
