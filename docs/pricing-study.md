# Pricing study — القاعدة النورانية (checked 2026-12-12)

Competitor prices are public App Store / store-listing prices in USD, checked
2026-12-12. "Verified" = seen on the store listing itself; aggregator figures
(appshunter/apppricer) are marked as such.

## Direct competitors

| App | Monthly | Yearly | Lifetime | Notes |
| --- | ---: | ---: | ---: | --- |
| Noorani Qaida: Learn Quran (Noorania, id6804581435) | $0.99–1.49 | $4.99–9.99 | remove-ads $2.99–5.99 | Verified on App Store listing; ad-supported, voice-practice add-on |
| Noorani Qaida — Learn Quran AI (id6829692540) | $7.99 | $39.99 | $79.99 | Aggregator (appshunter); AI pronunciation checks 150/day, 3-day trial |
| Quran Tutor: Learn to Read (id6807263420) | weekly $3.99 | $39.99 | — | Verified on App Store listing; Qaida course + reciters/translations |
| NOOR — Teaches Quran for Kids (id6739999507) | $9.99 | $49.99 | — | Aggregator (appshunter); kids quests, subscription required |
| QuranKids | $7.99 | $49.99 | — | Aggregator (appshunter) |
| Holy Quran: Offline MP3 Audio (id6836288264) | weekly $2.99 | $29.99 | — | Aggregator (appyonder); Qaida lessons inside a Quran app |
| nooraniqaida.online | — | — | planned ~€15 one-time family license | Publisher FAQ; currently free, 17 lessons + 6 bonus |

Sources: apps.apple.com listings above; appshunter.io compare pages for
id6829692540 / id6739999507; appyonder.com id6836288264;
nooraniqaida.online/en/faq. All checked 2026-12-12.

## Ours

17 lessons with embedded audio in every lesson, quizzes, frequent-word sets,
MSA starter topics, full Quran reader with recitations, 9 locales, no ads
ever. No AI scoring and no kids-quest gamification, so pricing at the
AI/kids premium level ($39.99–49.99/yr, $79.99 lifetime) is not justified;
pricing at the ad-supported level ($4.99–9.99/yr) undervalues a complete,
ad-free, 9-locale course.

## Decision (best value, not cheapest)

| Product | Before (US/Apple) | Before (Play base, non-US) | After (USD) |
| --- | ---: | ---: | ---: |
| Pro Yearly | $4.99 | $34.99 | **$19.99** |
| Pro Yearly (Welcome, −30%) | $3.33 | $23.33 | **$13.99** |
| Pro Lifetime | $9.99 | $69.99 | **$39.99** |
| Pro Lifetime (Welcome, −30%) | $6.99 | $46.66 | **$27.99** |

Half the yearly price of the AI Qaida competitor and less than half its
lifetime, with more locales and no ads; well above the ad-supported apps.
Play regional prices are scaled by target/old-base (docs/price-table.md
purchasing-power differences preserved), US set exactly. Apple uses the USA
price point plus equalizations; existing subscribers are grandfathered
(preserveCurrentPrice). Applied by tools/pricing.py via the pricing workflow;
RevenueCat products/offerings/entitlement are unchanged (store prices flow
through). No monthly/weekly plan (finite content, decision 2026-12-06).
