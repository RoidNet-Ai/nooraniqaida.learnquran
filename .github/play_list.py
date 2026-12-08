import sys,json
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
r=s.get(B+'/subscriptions'); print('LSUB',r.status_code,[(x['productId'],[b['basePlanId'] for b in x['basePlans']]) for x in r.json().get('subscriptions',[])] if r.ok else r.text[:200])
r=s.get(B+'/oneTimeProducts'); print('LOTP',r.status_code,[x['productId'] for x in r.json().get('oneTimeProducts',[])] if r.ok else r.text[:200])
