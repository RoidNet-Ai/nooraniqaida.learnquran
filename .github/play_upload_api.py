import json,sys,os
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg='com.roidnet.nooraniqaida.learnquran'; code=int(sys.argv[1]); aab=sys.argv[2]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
e=s.post(B+'/edits',json={}); print('EDIT',e.status_code,e.text[:300]); eid=e.json()['id']
def tracks(tag):
    t=s.get(B+f'/edits/{eid}/tracks'); print(tag,t.status_code)
    for tr in t.json().get('tracks',[]):
        if tr['track']=='production':
            print('TRACK production',[(r.get('status'),r.get('versionCodes'),r.get('name')) for r in tr.get('releases',[])])
            print('RELEASE_JSON',json.dumps(tr.get('releases',[]))[:4000])
tracks('TRACKS_BEFORE')
b=s.get(B+f'/edits/{eid}/bundles'); print('BUNDLES',b.status_code,[x.get('versionCode') for x in b.json().get('bundles',[])])
if code not in [x.get('versionCode') for x in b.json().get('bundles',[])]:
    with open(aab,'rb') as f: data=f.read()
    u=s.post(f'https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{pkg}/edits/{eid}/bundles',
             params={'uploadType':'media'},data=data,headers={'Content-Type':'application/octet-stream'})
    print('UPLOAD_BUNDLE',u.status_code,u.text[:1000])
    if u.status_code>=400: s.delete(B+f'/edits/{eid}'); sys.exit(1)
locales=['en-US','ar','tr-TR','es-ES','id','ur','fr-FR','de-DE','bn-BD']
notes=[]
for loc in locales:
    txt=open(f'fastlane/metadata/android/{loc}/changelogs/{code}.txt').read().strip()
    notes.append({'language':loc,'text':txt}); print('NOTE',loc,len(txt))
release={'name':f'1.1.2 ({code})','versionCodes':[str(code)],'status':'completed','releaseNotes':notes}
u=s.put(B+f'/edits/{eid}/tracks/production',json={'track':'production','releases':[release]})
print('PUT_TRACK',u.status_code,u.text[:2000])
if u.status_code>=400: s.delete(B+f'/edits/{eid}'); sys.exit(1)
v=s.post(B+f'/edits/{eid}:validate'); print('VALIDATE',v.status_code,v.text[:1000])
r=s.post(B+f'/edits/{eid}:commit',params={'changesNotSentForReview':'false'})
print('COMMIT_SEND_FOR_REVIEW',r.status_code,r.text[:2000])
if r.status_code>=400: s.delete(B+f'/edits/{eid}'); sys.exit(1)
print('UPLOAD_OK')
