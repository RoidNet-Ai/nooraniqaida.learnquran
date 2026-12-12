import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
def tracks(eid):
    t=s.get(B+f'/edits/{eid}/tracks'); print('TRACKS',t.status_code)
    for tr in t.json().get('tracks',[]):
        if tr['track']=='production':
            print('TRACK production',[(r.get('status'),r.get('versionCodes'),r.get('name')) for r in tr.get('releases',[])]); print('RELEASE_JSON',json.dumps(tr.get('releases',[]))[:3000])
e=s.post(B+'/edits',json={}); print('EDIT',e.status_code,e.text[:500])
eid=e.json()['id']
tracks(eid)
# Ensure production release targets all countries (first-release dashboard step).
t=s.get(B+f'/edits/{eid}/tracks/production'); print('GET_TRACK',t.status_code)
prod=t.json(); prod['releases'][0]['countryTargeting']={'includeRestOfWorld':True}
u=s.put(B+f'/edits/{eid}/tracks/production',json=prod); print('PUT_TRACK_COUNTRIES',u.status_code,u.text[:1000])
if u.status_code>=400:
    s.delete(B+f'/edits/{eid}'); sys.exit(1)
# Commit with changesNotSentForReview=false explicitly sends pending changes for review.
r=s.post(B+f'/edits/{eid}:commit',params={'changesNotSentForReview':'false'})
print('COMMIT_SEND_FOR_REVIEW',r.status_code,r.text[:2000])
if r.status_code>=400:
    s.delete(B+f'/edits/{eid}')
    sys.exit(1)
e2=s.post(B+'/edits',json={}); print('VERIFY_EDIT',e2.status_code)
eid2=e2.json()['id']; tracks(eid2); s.delete(B+f'/edits/{eid2}')
print('SENT_FOR_REVIEW_OK')
