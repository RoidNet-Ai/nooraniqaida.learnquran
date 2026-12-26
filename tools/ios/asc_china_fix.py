#!/usr/bin/env python3
"""China mainland permit rejection fix: remove CHN availability, update
review notes, release AFTER_APPROVAL, cancel rejected submission, resubmit
version+products together. Modes: inspect | apply."""
import os,sys,time,json
import jwt,requests
MODE=sys.argv[1] if len(sys.argv)>1 else 'inspect'
VERSION='1.1.2'; API='https://api.appstoreconnect.apple.com'
BUNDLE=os.environ.get('BUNDLE_ID','com.roidnet.nooraniqaida.learnquran')
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(m,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(m,API+path,headers=h,params=params,json=body,timeout=60)
    d=r.json() if r.content else {}
    print(m,path,'->',r.status_code,flush=True)
    if r.status_code>=300: print(json.dumps(d)[:3000],flush=True)
    return r.status_code,d
def getall(path,**params):
    out,url,first=[],path,True
    while url:
        if first: _,d=call('GET',url,**params); first=False
        else: d=requests.get(url,headers={'Authorization':'Bearer '+token()},timeout=60).json()
        out+=d.get('data',[]); url=(d.get('links') or {}).get('next')
    return out
_,d=call('GET','/v1/apps',**{'filter[bundleId]':BUNDLE}); app=d['data'][0]['id']; print('APP',app,flush=True)
vers=getall(f'/v1/apps/{app}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
ver=[v for v in vers if v['attributes'].get('versionString')==VERSION][0]
def items():
    it=[('appStoreVersion','appStoreVersions',ver['id'],VERSION)]
    for iap in getall(f'/v1/apps/{app}/inAppPurchasesV2'):
        pid=iap['attributes']['productId']; print('IAP',pid,iap['attributes'].get('state'),flush=True)
        for iv in getall(f"/v2/inAppPurchases/{iap['id']}/versions"):
            print(' IAPVERSION',iv['id'],iv['attributes'],flush=True)
            if iv['attributes'].get('state') in ('READY_TO_SUBMIT','PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW','DEVELOPER_REJECTED'):
                it.append(('inAppPurchaseVersion','inAppPurchaseVersions',iv['id'],pid))
    for g in getall(f'/v1/apps/{app}/subscriptionGroups'):
        for gv in getall(f"/v1/subscriptionGroups/{g['id']}/versions"):
            print('GROUPVERSION',gv['id'],gv['attributes'],flush=True)
            if gv['attributes'].get('state') in ('READY_TO_SUBMIT','PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW','DEVELOPER_REJECTED'):
                it.append(('subscriptionGroupVersion','subscriptionGroupVersions',gv['id'],'group'))
        for sub in getall(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
            pid=sub['attributes']['productId']; print('SUB',pid,sub['attributes'].get('state'),flush=True)
            for sv in getall(f"/v1/subscriptions/{sub['id']}/versions"):
                print(' SUBVERSION',sv['id'],sv['attributes'],flush=True)
                if sv['attributes'].get('state') in ('READY_TO_SUBMIT','PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW','DEVELOPER_REJECTED'):
                    it.append(('subscriptionVersion','subscriptionVersions',sv['id'],pid))
    print('ITEMS',[(i[0],i[3]) for i in it],flush=True); return it
def report(label):
    _,d=call('GET',f"/v1/appStoreVersions/{ver['id']}"); a=d['data']['attributes']
    print(label,'VERSION',a.get('versionString'),'state=',a.get('appStoreState'),a.get('appVersionState'),'releaseType=',a.get('releaseType'),flush=True)
    _,bd=call('GET',f"/v1/appStoreVersions/{ver['id']}/build"); b=bd.get('data') or {}
    print(label,'BUILD',(b.get('attributes') or {}).get('version'),(b.get('attributes') or {}).get('processingState'),flush=True)
    st,ad=call('GET',f'/v2/appAvailabilities/{app}')
    terr=[]
    if st==200 and ad.get('data'):
        av=ad['data']; terr=getall(f"/v2/appAvailabilities/{av['id']}/territoryAvailabilities",**{'limit':200,'include':'territory'})
        def tid(t): return (t.get('relationships',{}).get('territory',{}).get('data') or {}).get('id')
        avail=[tid(t) for t in terr if (t.get('attributes') or {}).get('available')]
        print(label,'AVAILABILITY id=',av['id'],'availableInNewTerritories=',(av.get('attributes') or {}).get('availableInNewTerritories'),'total=',len(terr),'available=',len(avail),'CHN=',('CHN' in avail),'TUR=',('TUR' in avail),'USA=',('USA' in avail),flush=True)
    else: print(label,'AVAILABILITY MISSING',st,flush=True)
    subs=getall(f'/v1/apps/{app}/reviewSubmissions',**{'filter[platform]':'IOS','limit':20})
    for rs in subs: print(label,'REVIEW_SUBMISSION',rs['id'],rs['attributes'],flush=True)
    st,rd=call('GET',f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
    notes=((rd.get('data') or {}).get('attributes') or {}).get('notes') or ''
    print(label,'NOTES_LEN',len(notes),'china_line=',('not distributed in mainland China' in notes),flush=True)
    return terr,subs
terr,subs=report('BEFORE'); it=items()
if MODE=='inspect': sys.exit(0)
# 1) Remove CHN: PATCH its territoryAvailability, fallback recreate set.
def tid(t): return (t.get('relationships',{}).get('territory',{}).get('data') or {}).get('id')
chn=[t for t in terr if tid(t)=='CHN']
removed=False
if chn and (chn[0].get('attributes') or {}).get('available'):
    for base in ('/v2/territoryAvailabilities/','/v1/territoryAvailabilities/'):
        st,_=call('PATCH',base+chn[0]['id'],{'data':{'type':'territoryAvailabilities','id':chn[0]['id'],'attributes':{'available':False}}})
        print('PATCH_CHN_UNAVAILABLE',base,st,flush=True)
        if st<300: removed=True; break
    if not removed:
        keep=[tid(t) for t in terr if tid(t)!='CHN']
        inc=[{'type':'territoryAvailabilities','id':'${'+str(i)+'}','attributes':{'available':True,'preOrderEnabled':False},'relationships':{'territory':{'data':{'type':'territories','id':x}}}} for i,x in enumerate(keep)]
        body={'data':{'type':'appAvailabilities','attributes':{'availableInNewTerritories':False},'relationships':{'app':{'data':{'type':'apps','id':app}},'territoryAvailabilities':{'data':[{'type':'territoryAvailabilities','id':x['id']} for x in inc]}}},'included':inc}
        st,_=call('POST','/v2/appAvailabilities',body); print('RECREATE_AVAILABILITY_NO_CHN',st,'keep=',len(keep),flush=True)
        removed=st<300
else:
    print('CHN_ALREADY_UNAVAILABLE',flush=True); removed=True
# availableInNewTerritories=false so future territories cannot re-add exposure silently
st,ad=call('GET',f'/v2/appAvailabilities/{app}')
if st==200 and ad.get('data') and (ad['data'].get('attributes') or {}).get('availableInNewTerritories'):
    st2,_=call('PATCH',f"/v2/appAvailabilities/{ad['data']['id']}",{'data':{'type':'appAvailabilities','id':ad['data']['id'],'attributes':{'availableInNewTerritories':False}}})
    print('PATCH_AVAILABLE_IN_NEW_FALSE',st2,flush=True)
terr,subs=report('AFTER_AVAILABILITY')
if MODE=='availability': sys.exit(0 if removed else 1)
# 2) Review notes from repo file (includes China line)
notes=open('store/app_review_notes.txt').read()
st,rd=call('GET',f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
rid=(rd.get('data') or {}).get('id')
st,_=call('PATCH',f'/v1/appStoreReviewDetails/{rid}',{'data':{'type':'appStoreReviewDetails','id':rid,'attributes':{'notes':notes}}})
print('PATCH_NOTES',st,'len=',len(notes),flush=True)
# 3) Automatic release
st,_=call('PATCH',f"/v1/appStoreVersions/{ver['id']}",{'data':{'type':'appStoreVersions','id':ver['id'],'attributes':{'releaseType':'AFTER_APPROVAL'}}})
print('PATCH_RELEASE_AFTER_APPROVAL',st,flush=True)
# 4) Cancel rejected, resubmit combined
for rs in subs:
    if rs['attributes'].get('state')=='UNRESOLVED_ISSUES':
        st,_=call('PATCH',f"/v1/reviewSubmissions/{rs['id']}",{'data':{'type':'reviewSubmissions','id':rs['id'],'attributes':{'canceled':True}}})
        print('CANCEL_SUBMISSION',rs['id'],st,flush=True)
        for _ in range(60):
            _,d=call('GET',f"/v1/reviewSubmissions/{rs['id']}")
            state=(d.get('data') or {}).get('attributes',{}).get('state'); print('CANCEL_STATE',state,flush=True)
            if state=='COMPLETE': break
            time.sleep(10)
it=items()
st,d=call('POST','/v1/reviewSubmissions',{'data':{'type':'reviewSubmissions','attributes':{'platform':'IOS'},'relationships':{'app':{'data':{'type':'apps','id':app}}}}})
if st>=300: sys.exit(1)
rs_id=d['data']['id']; print('CREATED reviewSubmission',rs_id,d['data']['attributes'],flush=True)
failed=0
for rel,typ,rid2,label in it:
    st,_=call('POST','/v1/reviewSubmissionItems',{'data':{'type':'reviewSubmissionItems','relationships':{'reviewSubmission':{'data':{'type':'reviewSubmissions','id':rs_id}},rel:{'data':{'type':typ,'id':rid2}}}}})
    print('ADD ITEM',rel,label,st,flush=True); failed+=1 if st>=300 else 0
st,d=call('PATCH',f'/v1/reviewSubmissions/{rs_id}',{'data':{'type':'reviewSubmissions','id':rs_id,'attributes':{'submitted':True}}})
print('SUBMITTED',st,(d.get('data') or {}).get('attributes'),flush=True)
report('AFTER'); items()
sys.exit(0 if st<300 and not failed and removed else 1)
