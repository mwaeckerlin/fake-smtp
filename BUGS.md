# Bugs

## B1: The pipeline builds the image a second time

Fixed in 1.0.4. The npm script `test:image` ran `npm run build` before `tests/images.sh`. The reusable workflow builds the image in its step `build` and runs `npm test` afterwards, so the test step built the product image once more. That build resolved the parent images again; when one had been published in between, the cache missed and the whole image was built a second time.

`npm test` no longer builds the product image. `tests/images.sh` builds the private test image of its own, and `tests/pipeline-contract.sh` checks that no npm script of the tests builds an image.

Regression: `tests/pipeline-contract.sh`, `test_reads_built_image`.
