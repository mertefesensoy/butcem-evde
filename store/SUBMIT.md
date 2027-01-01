# Submitting Bütçem Evde to the App Store

Every field of App Store Connect, with the exact text to paste. Everything here is for the owner to enter; nobody else has signed in or sent anything.

**How sure this is.** Names of fields, limits and choices were compared with Apple's public help pages on 1 January 2027; each section links its page. The pages behind the sign-in couldn't be seen, so a field can stand in another place, or a question can be worded a little differently. If a question appears that isn't here, stop and ask before answering it.

`node scripts/store/check.mjs` fails when a text here differs from its file in [metadata/tr](metadata/tr) or [review-notes.md](review-notes.md).

## Before you start

1. The branch is merged into `main`, and the two addresses below open in a private browser window.
2. **An internal build first.** Build 1 is older than "Eldeki para". On GitHub: "Actions", "TestFlight", "Run workflow", branch `main`, purpose **internal test** (the default), then approve it. Install it from TestFlight over build 1 and try it with your own records.
3. **Then the build for the store.** First the [release checklist](../docs/process/RELEASE.md): the files of every earlier release have to open without a difference. Apple doesn't accept an internal build in the store. The same again with the purpose **App Store**. When the run is green, ask for its commit to be written into the list of releases; that is a small change on a branch, the last part of the checklist. App Store Connect needs a while to process the build.
4. Install that build from TestFlight and open it once. It is the one people will get.
5. In App Store Connect, [no agreement may be waiting](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/). A free app needs no Paid Apps Agreement, no bank details and no tax forms.

## 1. The version: "iOS App", 1.0

[Apple's list of these fields](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)

### Screenshots

[Sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [How to upload](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots/)

Upload all six of a folder at once and check that they stand in the order 1 to 6. The first three show in search results.

| Display in App Store Connect | Folder | Size |
|---|---|---|
| iPhone with Dynamic Island, medium (6.3"), required | [screenshots/iphone-6.3](screenshots/iphone-6.3) | 1206 × 2622 |
| iPhone with Dynamic Island, large (6.9") | [screenshots/iphone-6.9](screenshots/iphone-6.9) | 1320 × 2868 |

| Picture | Caption | Screen in it |
|---|---|---|
| 1 | Ev bütçen tek yerde | Özet |
| 2 | Damlaya damlaya göl olur | Hedef |
| 3 | Bu ay ne kaldı? | Aylar, one month |
| 4 | Kaç taksit kaldı? | Borç |
| 5 | Hisse, fon ve altın | Yatırım |
| 6 | Yazdıkların evde kalır | Aylar, the list |

No app preview (video), no pictures for iPad or Apple Watch: the app is for iPhone. From April 2027 Apple also asks for iPhone Duo pictures, for apps built with the iOS 27.1 SDK or later. If you submit after that, these have to be made first.

### Promotional Text

Up to 170 characters. It can be changed later without a new version.

```text
Gelirini, giderini, taksitlerini ve birikimini kendin yaz. Hedefine ne kadar kaldığını bir gölün su seviyesinden gör.
```

### Description

```text
Damlaya damlaya göl olur. Bütçem Evde, gelirini, giderini, yatırımlarını ve taksitlerini kendin yazdığın bir defterdir. Yazdıklarını toplar ve üç soruya cevap verir: Taksitlerim bitince neyim kalıyor? Bu ay ne kaldı? Hedefime ne kadar var?

HEDEF
Tek bir büyük hedef seç. Ekran bir göldür: dibi sıfır, üstteki çizgi hedefin fiyatı, su da biriktirdiğin kadar. Her ay ne kadar ayırdığını yazarsan hedefe hangi ayda ulaşacağını hesaplar.

ÖZET VE AYLAR
Eldeki paran, net varlığın, bu ayın geliri ve gideri, ay ay ve yıl yıl karşılaştırma. Gelirin eldeki parana eklenir, giderin ve yatırımın ondan düşer. Yatırım gider sayılmaz. Satış, transfer ve devreden para gelir ve gider toplamlarına karışmaz.

BORÇ
Kart taksitlerinin hangi ay ne kadar tutacağını, her borçta kaç taksit kaldığını gör. Kart taksitlerini ayrıca gider olarak yazma; kart ödemesinin içindedir.

YATIRIM
Hisse, fon, altın ve dolar varlıklarını alış fiyatıyla yaz. Güncel fiyatı da sen girersin; uygulama internetten fiyat çekmez.

SENDE KALIR
Adındaki "evde" bunu da söyler: yazdıkların evde, kendi telefonunda durur. Hesap açmazsın. Uygulama internete bağlanmaz, reklam göstermez, seni izlemez. İstersen Face ID ile kilitle, istediğin zaman yedek al.

Bütçem Evde bir banka ya da yatırım uygulaması değildir. Hiçbir hesaba bağlanmaz, para taşımaz ve ne alıp satacağını söylemez.
```

### Keywords

Up to 100 bytes, no space after the commas.

```text
bütçe,taksit,harcama,tasarruf,birikim,borç,altın,hisse,fon,döviz,kredi,varlık,maaş,portföy
```

### Support URL

```text
https://mertefesensoy.github.io/butcem-evde/destek/
```

### Marketing URL

Leave it empty. It is optional.

### Version

```text
1.0
```

### Copyright

Apple adds the © itself.

```text
2027 Mert Efe Şensoy
```

Apple describes this field as the person or entity that owns the exclusive rights to the app. Part of the code and the rules come from the original demo. Settle those rights in writing before you enter this.

### Build

[Choosing a build](https://developer.apple.com/help/app-store-connect/manage-builds/choose-a-build-to-submit/): "Build", "+", the new build, "Done". Not build 1.

**Encryption.** The app says in its own settings that it uses no encryption beyond Apple's system (`ITSAppUsesNonExemptEncryption` is `NO`), so App Store Connect shouldn't ask. If it does: the app uses none of the listed algorithms itself, and [needs no documents](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/).

### Game Center, In-App Purchases, App Clip, iMessage

Nothing. The app has none of them.

### App Review Information

| Field | Enter |
|---|---|
| Sign-in required | Not ticked. The app has no account |
| First name, last name | Mert Efe, Şensoy |
| Phone number | Yours, with + and the country code. Only Apple sees it, and it isn't kept in this repository |
| Email | sensoymertefe@gmail.com |
| Attachment | None |

**Notes**, up to 4000 bytes:

```text
Bütçem Evde ("My budget, at home") is a personal notebook for a household budget. The person types every figure. The app adds the figures up on the phone and shows the results.

It performs no financial service (guidelines 3.2.1(viii) and 5.1.1(ix)):

- It doesn't connect to a bank, broker, exchange or payment provider, and asks for no account or card numbers.
- It holds, moves, lends and invests no money, and takes no payments.
- It offers no trading and no advice. Prices are typed in by the person, not fetched.
- It makes no network calls at all. It works fully in Airplane Mode, which is a quick way to check this. The one way out is the row "Destek" (Support) in Settings, which opens the Mail app with our address.

No sign-in is needed. To see every screen with invented figures, open Settings (the gear, "Ayarlar") and choose "Örnek verilerle gez" ("Look around with sample data"). The app is in Turkish only, on every phone.

Optional features:

- Face ID lock: off by default. Settings ("Ayarlar"), "Kilit".
- Instalment reminders: local notifications, off by default. Settings, "Hatırlatmalar".
- Siri and Shortcuts: "Bütçem Evde ile kayıt ekle" ("Add a record with Bütçem Evde").

The App Store pictures show the app's own screens with its sample data, placed in a drawing of a house.
```

### App Store Version Release

Choose **Manually release this version**. Then nothing goes live by surprise: after the approval you [press "Release This Version"](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option/) yourself. It can take up to 24 hours until everybody sees it.

"What's New in This Version" doesn't exist for a first version.

## 2. General, App Information

[Apple's list of these fields](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)

### Name

```text
Bütçem Evde
```

### Subtitle

```text
Gelir, gider, yatırım, hedef
```

### The other fields

| Field | Choose | Why |
|---|---|---|
| Primary language | Turkish | Set when the app was created |
| Bundle ID, SKU | `com.mertefesensoy.butcemevde`, `butcemevde-ios` | Set when the app was created |
| Primary category | Finance | People look for it there. Another one would look like avoiding the rules for money apps |
| Secondary category | None | |
| [Content rights](https://developer.apple.com/documentation/appstoreconnectapi/app/attributes-data.dictionary) | No, it doesn't contain, show or access third-party content | The app shows only what the person types and its own drawings. Apple's public pages don't give the exact words of the question |
| License agreement | Apple's standard one (leave as it is) | |
| App encryption documentation | None | See "Build" |
| [Regulated medical device](https://developer.apple.com/help/app-store-connect/manage-app-information/declare-regulated-medical-device-status/) | No, if it asks | It is meant for apps about health |

### Age rating

"Age Ratings", "Set Up Age Ratings". [How it works](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/) · [What each question means](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)

Apple's page names the questions, but not the answers they offer. Everywhere choose the one that means no: "No" or "None".

| Group | Questions | Answer |
|---|---|---|
| In-App Controls | Parental Controls; Age Assurance | No |
| Capabilities | Unrestricted Web Access; User-Generated Content; Social Media; Social Media Disabled for Users Under 13; Messaging and Chat; Shared Location; Advertising | No |
| Mature Themes | Profanity or Crude Humor; Horror/Fear Themes; Alcohol, Tobacco, or Drug Use or References; Dating and Relationships | No / None |
| Medical or Wellness | Medical or Treatment Information; Health or Wellness Topics | No / None |
| Sexuality or Nudity | Mature or Suggestive Themes; Sexual Content or Nudity; Graphic Sexual Content and Nudity | None |
| Violence | Cartoon or Fantasy Violence; Realistic Violence; Prolonged Graphic or Sadistic Realistic Violence; Guns or Other Weapons | None |
| Chance-Based Activities | Gambling; Simulated Gambling; Contests; Loot Boxes | No / None. Writing down stocks or gold isn't gambling, and nothing can be bought in the app |
| Last step | Age Categories and Override | Not Applicable |
| Last step | Age Suitability URL (Optional) | Empty |

Result: **4+**. Some countries show their own label instead.

## 3. General, App Compliance

### Trader status in the EU

[Apple's page](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/). "Business", "Agreements", "Compliance", "Digital Services Act", "Complete Compliance Requirements". Apple wants an answer even from apps that aren't sold in the EU.

**This is your decision, and this page is no legal advice.** EU law asks whether you offer the app as part of a trade, business or profession.

| | "This is not a trader account" | "This is a trader account" |
|---|---|---|
| Fits | Somebody who makes an app as a hobby, without earning from it | Somebody who earns with the app, shows ads in it, is registered for VAT, or made it for their business or profession |
| What people in the EU see | That consumer rights don't apply to contracts between them and you | Your address or P.O. box, phone number and email, on the app's page |
| What Apple asks for | No contact details | A code sent to your email and your phone, a document that proves the address, payment details if they are missing, and a declaration that you follow EU law |

What speaks for "not a trader": the app is free, has no ads, sells nothing and collects nothing. What could speak against it: if you work as a developer and the app advertises your work, or if you plan to earn with it. If one of these is true, ask somebody who knows the law before you answer. Apple writes that the status of a single app can be changed later; for the answer of the whole account its page doesn't say so.

### China mainland

[Apple's page](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/) has two declarations for every app: "App Compliance", "Edit", then "Save". Without them the app isn't offered there; everywhere else it still is.

| Declaration | Answer |
|---|---|
| AI-Generated or Synthetic Content | No. The app makes none |
| Security Assessment | The app has nothing that needs one. If Apple wants proof of an assessment anyway, leave it open: then the app is offered everywhere but in China mainland |

A third one, about telecom fraud, is only for organizations based in China. South Korea asks only developers who are based there.

## 4. App Privacy

[How it works](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/) · [What counts as collecting](https://developer.apple.com/app-store/app-privacy-details/)

### Privacy Policy URL

```text
https://mertefesensoy.github.io/butcem-evde/gizlilik/
```

### Data collection

"Get Started", **No, we do not collect data from this app**, "Save", then **Publish** if the button is there (Apple's page names it only for apps that collect data). The store page then says "Data Not Collected".

Why this is true: Apple means data that leaves the phone for you or a partner. The app makes no network calls, and CI checks that on every change. The row "Destek" only opens the Mail app; what somebody writes there is an email, sent by them and not by the app.

## 5. Pricing and Availability

| Field | Choose | Page |
|---|---|---|
| Price | Free (0), base country Türkiye | [Set a price](https://developer.apple.com/help/app-store-connect/manage-app-pricing/set-a-price/) |
| Tax category | App Store software (already chosen) | [Tax category](https://developer.apple.com/help/app-store-connect/manage-app-information/set-a-tax-category/) |
| Availability | All Countries or Regions | [Availability](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store/) |
| Pre-order | No | |
| Mac with Apple silicon | Untick "Make this app available" | [Mac](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-of-iphone-and-ipad-apps-on-macs-with-apple-silicon/) |
| Apple Vision Pro | Untick "Make this app available" | [Vision Pro](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-of-iphone-and-ipad-apps-on-apple-vision-pro/) |

The last two are my recommendation: nobody has tried the app on a Mac or a Vision Pro. You can tick them later.

[Accessibility labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/manage-accessibility-nutrition-labels/) are optional and can be published only once the app is live. Leave them for later.

## 6. Submit

[Apple's page](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/)

1. On the version's page: "Save", then **Add for Review**. If something is missing, App Store Connect lists it.
2. Under "Draft Submissions": **Submit for Review**.
3. If Apple refuses the app or asks something, don't answer in a hurry: [review-notes.md](review-notes.md#if-apple-refuses-it-anyway) says what to reply. The risk is guideline 3.2.1(viii): money management apps should come from the institution that performs the service. This app performs none.
4. After the approval: **Release This Version**.
