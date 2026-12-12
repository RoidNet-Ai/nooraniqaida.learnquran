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
d=s.get(B+f'/edits/{eid}/details'); print('DETAILS',d.status_code,d.text[:1500])
det=d.json() if d.status_code==200 else {}
want={'contactEmail':'info@roidnet.com','contactPhone':'+905510185488','contactWebsite':'https://roidnet.com','defaultLanguage':det.get('defaultLanguage') or 'en-US'}
if any(det.get(k)!=v for k,v in want.items()):
    det.update(want)
    u=s.put(B+f'/edits/{eid}/details',json=det); print('PUT_DETAILS',u.status_code,u.text[:1000])
l=s.get(B+f'/edits/{eid}/listings'); print('LISTINGS',l.status_code,[x.get('language') for x in l.json().get('listings',[])] if l.status_code==200 else l.text[:500])
import csv as _csv,io as _io
_rows=list(_csv.reader(open('store/data_safety.csv')))
_sel={'PSL_USER_ACCOUNT','PSL_PURCHASE_HISTORY','PSL_DEVICE_ID'}
_rows=[r for r in _rows if not r[0].startswith('PSL_DATA_USAGE_RESPONSES:') or r[0].split(':')[1] in _sel]
_buf=_io.StringIO(); _csv.writer(_buf).writerows(_rows); csv=_buf.getvalue()
ds=s.post(B+'/dataSafety',json={'safetyLabels':csv}); print('DATA_SAFETY_UPLOAD',ds.status_code,ds.text[:1000])
v=s.post(B+f'/edits/{eid}:validate'); print('VALIDATE',v.status_code,v.text[:1000])
# Commit with changesNotSentForReview=false explicitly sends pending changes for review.
r=s.post(B+f'/edits/{eid}:commit',params={'changesNotSentForReview':'false'})
print('COMMIT_SEND_FOR_REVIEW',r.status_code,r.text[:2000])
if r.status_code>=400:
    s.delete(B+f'/edits/{eid}')
    sys.exit(1)
e2=s.post(B+'/edits',json={}); print('VERIFY_EDIT',e2.status_code)
eid2=e2.json()['id']; tracks(eid2); s.delete(B+f'/edits/{eid2}')
print('SENT_FOR_REVIEW_OK')
