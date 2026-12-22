#!/usr/bin/env python3
"""Preventive Apple EULA fix (learnarabic/yds lesson 2026-12-15).
inspect: read-only report. apply: append labeled Terms/Privacy footer to
descriptions missing links (never cancels/withdraws submission), set
releaseType MANUAL, create appAvailability all territories if missing.
"""
import os, sys, time, json
import jwt, requests
MODE=sys.argv[1] if len(sys.argv)>1 else 'inspect'
VERSION=sys.argv[2] if len(sys.argv)>2 else '1.1.1'
API='https://api.appstoreconnect.apple.com'
BUNDLE=os.environ.get('BUNDLE_ID','com.roidnet.nooraniqaida.learnquran')
TERMS='https://roidnet.com/links/app-terms.html'
PRIVACY='https://roidnet.com/links/app-privacy.html'
FOOTERS={
 'en-US':('Support: info@roidnet.com',f'Privacy Policy: {PRIVACY}',f'Terms of Use (EULA): {TERMS}'),
 'ar-SA':('للدعم والاستفسارات: info@roidnet.com',f'سياسة الخصوصية: {PRIVACY}',f'شروط الاستخدام (EULA): {TERMS}'),
 'bn-BD':('সহায়তা: info@roidnet.com',f'গোপনীয়তা নীতি: {PRIVACY}',f'ব্যবহারের শর্তাবলী (EULA): {TERMS}'),
 'de-DE':('Support: info@roidnet.com',f'Datenschutzerklärung: {PRIVACY}',f'Nutzungsbedingungen (EULA): {TERMS}'),
 'es-ES':('Soporte: info@roidnet.com',f'Política de privacidad: {PRIVACY}',f'Términos de uso (EULA): {TERMS}'),
 'fr-FR':('Assistance : info@roidnet.com',f'Politique de confidentialité : {PRIVACY}',f"Conditions d'utilisation (EULA) : {TERMS}"),
 'id':('Dukungan: info@roidnet.com',f'Kebijakan Privasi: {PRIVACY}',f'Syarat Penggunaan (EULA): {TERMS}'),
 'tr':('Destek: info@roidnet.com',f'Gizlilik Politikası: {PRIVACY}',f'Kullanım Şartları (EULA): {TERMS}'),
 'ur-PK':('مدد: info@roidnet.com',f'رازداری کی پالیسی: {PRIVACY}',f'استعمال کی شرائط (EULA): {TERMS}'),
}
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(method,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(method,API+path,headers=h,params=params,json=body,timeout=60)
    d=r.json() if r.content else {}
    print(method,path,'->',r.status_code,flush=True)
    if r.status_code>=300: print(json.dumps(d)[:3000],flush=True)
    return r.status_code,d
def getall(path,**params):
    out,url,first=[],path,True
    while url:
        if first: _,d=call('GET',url,**params); first=False
        else: d=requests.get(url,headers={'Authorization':'Bearer '+token()},timeout=60).json()
        out+=d.get('data',[]); url=(d.get('links') or {}).get('next')
    return out
for u in (TERMS,PRIVACY):
    r=requests.get(u,timeout=30); print('URL_CHECK',u,r.status_code,flush=True)
_,d=call('GET','/v1/apps',**{'filter[bundleId]':BUNDLE})
app=d['data'][0]['id']; print('APP',app,flush=True)
vers=getall(f'/v1/apps/{app}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
ver=[v for v in vers if v['attributes'].get('versionString')==VERSION][0]
def report(label):
    _,d=call('GET',f"/v1/appStoreVersions/{ver['id']}")
    a=(d.get('data') or {}).get('attributes') or {}
    print(label,'VERSION',a.get('versionString'),'state=',a.get('appStoreState'),a.get('appVersionState'),'releaseType=',a.get('releaseType'),flush=True)
    _,bd=call('GET',f"/v1/appStoreVersions/{ver['id']}/build")
    b=bd.get('data') or {}
    print(label,'BUILD',(b.get('attributes') or {}).get('version'),(b.get('attributes') or {}).get('processingState'),flush=True)
    locs=getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",**{'limit':50})
    for loc in sorted(locs,key=lambda x:x['attributes'].get('locale','')):
        la=loc['attributes']; desc=la.get('description') or ''
        print(label,'LOCALE',la.get('locale'),'terms=',TERMS in desc,'privacy=',PRIVACY in desc,'len=',len(desc),flush=True)
    st,ad=call('GET',f'/v2/appAvailabilities/{app}')
    if st==200 and ad.get('data'):
        av=ad['data']; aa=av.get('attributes') or {}
        terr=getall(f"/v2/appAvailabilities/{av['id']}/territoryAvailabilities",**{'limit':200,'include':'territory'})
        avail=[t for t in terr if (t.get('attributes') or {}).get('available')]
        ids=[(t.get('relationships',{}).get('territory',{}).get('data') or {}).get('id') for t in avail]
        print(label,'AVAILABILITY id=',av['id'],'availableInNewTerritories=',aa.get('availableInNewTerritories'),'territories_total=',len(terr),'available=',len(avail),'TUR=',('TUR' in ids),'USA=',('USA' in ids),flush=True)
    else:
        print(label,'AVAILABILITY MISSING status=',st,flush=True)
    return locs
locs=report('BEFORE')
if MODE=='apply':
    for loc in locs:
        la=loc['attributes']; locale=la.get('locale'); desc=la.get('description') or ''
        if TERMS in desc and PRIVACY in desc:
            print('SKIP_OK',locale,flush=True); continue
        footer='\n'.join(FOOTERS.get(locale,FOOTERS['en-US']))
        new=desc.rstrip()+'\n\n'+footer
        st,_=call('PATCH',f"/v1/appStoreVersionLocalizations/{loc['id']}",{'data':{'type':'appStoreVersionLocalizations','id':loc['id'],'attributes':{'description':new}}})
        print('PATCH_DESC',locale,st,flush=True)
    _,d=call('GET',f"/v1/appStoreVersions/{ver['id']}")
    if (d['data']['attributes'].get('releaseType'))!='MANUAL':
        st,_=call('PATCH',f"/v1/appStoreVersions/{ver['id']}",{'data':{'type':'appStoreVersions','id':ver['id'],'attributes':{'releaseType':'AFTER_APPROVAL'}}})
        print('PATCH_RELEASE_TYPE_MANUAL',st,flush=True)
    st,ad=call('GET',f'/v2/appAvailabilities/{app}')
    if not (st==200 and ad.get('data')):
        terrs=getall('/v1/territories',**{'limit':200,'include':'territory'})
        print('TERRITORIES_ALL',len(terrs),flush=True)
        inc=[{'type':'territoryAvailabilities','id':'${'+str(i)+'}','attributes':{'available':True,'preOrderEnabled':False},'relationships':{'territory':{'data':{'type':'territories','id':t['id']}}}} for i,t in enumerate(terrs)]
        body={'data':{'type':'appAvailabilities','attributes':{'availableInNewTerritories':True},'relationships':{'app':{'data':{'type':'apps','id':app}},'territoryAvailabilities':{'data':[{'type':'territoryAvailabilities','id':x['id']} for x in inc]}}},'included':inc}
        st,_=call('POST','/v2/appAvailabilities',body)
        print('CREATE_AVAILABILITY',st,flush=True)
    report('AFTER')
print('DONE',MODE,flush=True)
