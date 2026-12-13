#!/usr/bin/env python3
"""Fill App Review Notes proactively (Muhammad rule 2026-12-13)."""
import os, sys, time, json
import jwt, requests
API='https://api.appstoreconnect.apple.com'
BUNDLE=os.environ['BUNDLE_ID']; VERSION=sys.argv[1] if len(sys.argv)>1 else '1.1.1'
NOTES=open('store/app_review_notes.txt').read()
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(method,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(method,API+path,headers=h,params=params,json=body)
    d=r.json() if r.content else {}
    print(method,path,'->',r.status_code)
    if r.status_code>=300: print(json.dumps(d)[:6000])
    return r.status_code,d
_,d=call('GET','/v1/apps',**{'filter[bundleId]':BUNDLE})
app=d['data'][0]['id']; print('APP',app)
_,d=call('GET',f'/v1/apps/{app}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
ver=[v for v in d['data'] if v['attributes'].get('versionString')==VERSION][0]
print('VERSION',VERSION,ver['attributes'].get('appStoreState'),ver['id'])
st,d=call('GET',f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
rd=d.get('data')
if not rd:
    st,d=call('POST','/v1/appStoreReviewDetails',{'data':{'type':'appStoreReviewDetails','attributes':{'notes':NOTES},'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':ver['id']}}}}})
    print('CREATE_NOTES',st)
else:
    print('EXISTING_NOTES_LEN',len((rd.get('attributes') or {}).get('notes') or ''))
    st,d=call('PATCH',f"/v1/appStoreReviewDetails/{rd['id']}",{'data':{'type':'appStoreReviewDetails','id':rd['id'],'attributes':{'notes':NOTES}}})
    print('PATCH_NOTES',st)
st,d=call('GET',f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
attrs=(d.get('data') or {}).get('attributes') or {}
print('VERIFY_NOTES_LEN',len(attrs.get('notes') or ''))
print('VERIFY_NOTES_HEAD',(attrs.get('notes') or '')[:120])
sys.exit(0 if len(attrs.get('notes') or '')>=500 else 1)
