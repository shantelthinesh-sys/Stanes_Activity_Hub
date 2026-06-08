# TODO: Add required fields (DOB, Gender, Division) to Games Registration

- [x] Frontend: constrain Gender dropdown to Boys/Girls in existing Games registration form
- [x] Frontend: constrain Division dropdown to U12/U14/U17/U19 in existing Games registration form
- [x] Frontend: ensure DOB is date picker and required
- [x] Frontend: ensure Gender/Division/DOB required validation blocks submission
- [x] Frontend->Backend: submit payload includes `date_of_birth`, `gender`, `division` in `registrations.form_data`
- [x] Data consistency: also include legacy key `dob` for existing readers
- [ ] Database: add columns to `public.registrations` (date_of_birth, gender, division)
- [ ] Database: ensure any constraints/RLS allow inserts with these columns
- [ ] Data consistency check: verify Fixtures + Player Table pages render gender/division/dob correctly for both new and legacy records

