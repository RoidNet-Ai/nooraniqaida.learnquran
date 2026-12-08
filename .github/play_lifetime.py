import sys,json
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]; pid=sys.argv[2]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
usd={'currencyCode':'USD','units':sys.argv[3],'nanos':990000000}; eur={'currencyCode':'EUR','units':sys.argv[3],'nanos':990000000}
l={'packageName':pkg,'productId':pid,'listings':[{'languageCode':'en-US','title':'Pro Lifetime','description':'Unlocks all content and removes all ads.'}],
 'purchaseOptions':[{'purchaseOptionId':'lifetime','buyOption':{'legacyCompatible':True},
  'regionalPricingAndAvailabilityConfigs':[{'regionCode':'US','price':usd,'availability':'AVAILABLE'}],
  'newRegionsConfig':{'usdPrice':usd,'eurPrice':eur,'availability':'AVAILABLE'}}]}
r=s.post(B+'/oneTimeProducts:batchUpdate',json={'requests':[{'oneTimeProduct':l,'updateMask':'listings,purchaseOptions','regionsVersion':{'version':'2026/01'},'allowMissing':True,'latencyTolerance':'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]}); print('CREATE_OTP',r.status_code,r.text[:500])
if r.ok:
    r=s.post(B+f'/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates',json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':'lifetime'}}]}); print('ACTIVATE_OTP',r.status_code,r.text[:300])
r=s.get(B+f'/oneTimeProducts/{pid}'); print('READBACK',r.status_code,json.dumps(r.json())[:600])
