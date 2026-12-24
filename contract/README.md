# The API contract this SDK is made from

`courier/` is a copy of the Courier API contract from `waysdrop-api-spec`:
the OpenAPI file, the webhook schemas and their fixtures. `courier/SOURCE.json`
says which commit. Do not edit it by hand.

To take a newer contract and make the types, comments and error codes again
(one command, from the package's folder):

```bash
dart run tool/generate_courier.dart ../waysdrop-api-spec origin/v2
```

Without arguments it only makes the Dart files again from the copy. A test
fails when they are not up to date, and another when a method, a type or an
example no longer fits.

The copy is not part of the published package.
