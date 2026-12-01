# LAB4_PAM — MediCare (Flutter + REST API + Clean Architecture)

Aceeași aplicație și același design ca în LAB3, dar datele nu mai vin dintr-un
fișier JSON local: sunt preluate printr-un **serviciu Web REST** (HTTP + JSON):

```
https://test-api-jlbn.onrender.com/lab2026/v2/feed
https://test-api-jlbn.onrender.com/lab2026/v2/feed/details
```

## Pornire

```bash
flutter pub get
flutter run          # emulator sau telefon conectat prin USB, cu internet

# alt server (opțional):
flutter run --dart-define=API_BASE_URL=https://alt-server/lab2026/v2

# Teste (nu au nevoie de internet, folosesc un HTTP simulat)
flutter test
```

> Serverul este găzduit gratuit pe Render: dacă n-a fost accesat de ceva timp,
> „se trezește” la prima cerere, care poate dura până la ~1 minut. De aceea
> timeout-ul este de 60 s. Fără internet, aplicația afișează ecranul de eroare
> cu „Try again”.

## Serviciul Web (REST API)

| Metodă | Endpoint | Ce conține | Folosit în |
|---|---|---|---|
| GET | `/feed` | `user`, `notifications`, `appointment`, `healthServices`, `nearbyDoctors` | ecranul Home |
| GET | `/feed/details` | medic + clinică, `payment`, `details`, `workingHours`, `date` (sloturi cu `selected`) | ecranul Appointment |

API-ul este **doar pentru citire** (un `POST` primește `404`). De aceea:

* **favoritele** pornesc de la câmpul `isFavorite` din API, iar alegerile
  utilizatorului se salvează local (`MedicalLocalDataSource`);
* **programările noi** se salvează tot local și apar pe Home lângă programarea
  venită din API; un slot deja rezervat apare tăiat (conflict `409`).

Datele locale se țin în memorie, deci se pierd la repornirea aplicației.

## Clean Architecture

```
lib/
├── main.dart, app.dart          # pornire, providers, MaterialApp
├── core/                        # cod comun tuturor straturilor
│   ├── config/api_config.dart   # URL-ul API-ului (--dart-define) + timeout
│   ├── network/api_client.dart  # HTTP GET, timeout, jsonDecode, erori
│   ├── error/                   # exceptions (data) și failures (domain)
│   ├── utils/result.dart        # Result<T> = Ok(value) | Err(failure)
│   ├── di/injection.dart        # compoziția dependențelor (DI manual)
│   ├── router/ , theme/         # rute și temă (aceeași ca în LAB3)
├── domain/                      # NU depinde de Flutter, HTTP sau JSON
│   ├── entities/                # Doctor, Appointment, DoctorDetails, ...
│   ├── repositories/            # interfețe (contracte)
│   └── usecases/                # GetHomeOverview, GetDoctorDetails, SetFavorite, BookAppointment
├── data/                        # implementează contractele din domain
│   ├── models/                  # DTO-uri: FeedModel, DoctorModel, AppointmentModel,
│   │                            #   DoctorDetailsModel (fromJson / toJson / toEntity),
│   │                            #   DateTimeText ("22 October, 2023", "Sun 4", "10.00 AM")
│   ├── datasources/             # MedicalRemoteDataSource (GET /feed, /feed/details)
│   │                            # MedicalLocalDataSource (favorite + programări)
│   └── repositories/            # *RepositoryImpl + guard() (excepții -> Failure)
└── presentation/                # UI
    ├── cubits/                  # HomeCubit, FavoritesCubit, AppointmentDetailsCubit
    ├── screens/                 # Home, Favorites, AppointmentDetails, MainShell
    ├── widgets/                 # componente reutilizabile (DoctorCard, SlotSelector, StateViews...)
    └── utils/formatters.dart    # dată / preț -> text
```

Regula dependențelor: `presentation → domain ← data`. Trecerea de la serverul
local la API-ul de pe Render a schimbat aproape numai stratul `data`: ecranele
și use case-urile au rămas aceleași.

## Adaptarea datelor din API (în stratul `data`)

| În API | În aplicație |
|---|---|
| `"distance": "950 Sigrid Port - 753M from you"` | `address` + `distanceMeters` (pentru sortare) |
| `"specialty": "Dental Specialist"` | `serviceId: "tooth"` (pentru filtrul Health Services) |
| `appointment.doctor` fără `id` | id-ul medicului cu același nume sau unul generat din nume |
| `"date": "22 October, 2023"`, `"time": "08:00 AM - 10.30 AM"` | `DateTime` + ora de început / sfârșit |
| sloturi `"Sun 4"` | data reală: următoarea duminică de 4 (la programare) |
| `"selected": true` pe sloturi | ora/ziua selectate la deschiderea ecranului |
| `/feed/details` este același pentru orice medic | ecranul arată medicul apăsat + detaliile din API |

## Fluxul datelor (de prezentat)

### Citire — încărcarea ecranului Home

```
HomeScreen (BlocBuilder)          afișează LoadingView
   │  HomeCubit.loadData()        emit(loading)
   ▼
GetHomeOverview()                 4 apeluri în PARALEL (Future.wait pe record)
   ▼
ProfileRepository / DoctorRepository / AppointmentRepository   (interfețe din domain)
   ▼
*RepositoryImpl  ── guard() ──    prinde excepțiile și le transformă în Failure
   ▼
MedicalRemoteDataSourceImpl       cele 4 apeluri simultane împart O SINGURĂ cerere GET /feed
   ▼
ApiClient  ── http ──►  https://test-api-jlbn.onrender.com/lab2026/v2/feed
   ◄── 200 + JSON
ApiClient: jsonDecode (deserializare)
   ▼
FeedModel.fromJson  →  *Model.toEntity()    DTO → entitate din domain
   ▼
Result<HomeOverview>: Ok(...) sau Err(NetworkFailure / ServerFailure / ParsingFailure)
   ▼
HomeCubit: emit(success | empty | error)
   ▼
HomeScreen se reconstruiește: listă medici / EmptyView / ErrorView cu „Try again”
```

### Ecranul de detalii și programarea

* **Deschiderea detaliilor** → `AppointmentDetailsCubit.load()` → `GetDoctorDetails`
  → `GET /feed/details` → `DoctorDetailsModel.toEntity(doctor: medicul apăsat)`
  → se preselectează slotul marcat `selected` în API (dacă e liber).
* **Book an Appointment** → `AppointmentDetailsCubit.book()` → `BookAppointment`
  (validează slotul) → `AppointmentRepositoryImpl` → programarea se salvează în
  `MedicalLocalDataSource` → dialog de confirmare + `HomeCubit.loadData()`, ca să
  apară pe Home. Același slot rezervat a doua oară → `409` → SnackBar + slot tăiat.
* **Inimioara** → `FavoritesCubit.toggle()` face **optimistic update** (se
  schimbă imediat), apoi salvează alegerea; dacă eșuează, schimbarea se anulează
  și apare un mesaj de eroare.

## Stări și erori

| Situație | Ce vede utilizatorul |
|---|---|
| prima încărcare (poate dura dacă serverul „doarme”) | `LoadingView` (spinner + text) |
| succes / listă goală | conținutul / `EmptyView` |
| fără internet, timeout, server indisponibil | `ErrorView` „Cannot reach the server...” + „Try again” |
| pull-to-refresh eșuat | datele vechi rămân, SnackBar cu eroarea |
| programare în curs | butonul arată un spinner și este dezactivat |
| slot ocupat (409) | SnackBar + chip-ul tăiat și dezactivat |

## Teste (`flutter test`)

* `test/fixtures/` — răspunsurile reale ale celor două endpoint-uri.
* `test/helpers/fake_api.dart` — `MockClient` care imită API-ul pe baza
  fixture-urilor (erori de rețea și coduri HTTP pot fi forțate).
* `test/data` — `ApiClient` (URL, headere, erori), modele JSON și conversii de
  dată/oră, data source (o singură cerere pentru apeluri simultane),
  repository-uri (mapare excepții → Failure, favorite, programări, 409).
* `test/domain` — use case-uri cu repository-uri false (fără HTTP).
* `test/presentation` — Cubit-uri (loading/success/empty/error, optimistic update).
* `test/app_widget_test.dart` — flux complet UI → … → HTTP simulat.
