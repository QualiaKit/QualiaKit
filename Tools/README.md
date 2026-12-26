# Fixture and model tools

Run these commands from the repository root. The public checks use the Python
standard library and Swift. They do not download models or generate new outputs.

```sh
python3 Tools/CoreMLFixtures/verify.py
python3 Tools/TestingFixtures/generate.py
python3 Tools/ModelContract/reference_inference.py --schema-self-test
python3 Tools/ModelContract/reference_inference.py --comparator-self-test
python3 -m unittest discover -s Tools/ModelContract -p 'test_*.py'
swift test --package-path Tools/ModelContract
```

## Public fixtures

- `CoreMLFixtures` verifies synthetic models against independent arithmetic
  references. Its generator dependencies are pinned in `requirements.lock`.
- `BertFixtures` contains the synthetic BERT generator and a local model
  preparation script. Each lists its own dependencies.
- `TestingFixtures` verifies the tokenizer and session vectors in
  [testing-v2](../Tests/Fixtures/testing-v2). For a reviewed change, choose
  a new fixture version before using `--write`. The generator refuses to
  overwrite an existing version.

The library tests run with `swift test`. The independent package in
[Tests/Consumer](../Tests/Consumer) checks the public API and compiles the
README example with `swift test --package-path Tests/Consumer`.

## Legacy model verification

`ModelContract` is a separate Swift package. Its checks cover the model
manifest, file hashes, score transform and calibration records. The manual
protected workflow also runs the following command on a provisioned Mac.

```sh
python3.14 Tools/ModelContract/reference_inference.py --verify
```

This requires the toolchain in `ModelContract/requirements.lock` and licensed
assets at `QUALIAKIT_TEST_MODEL_PATH` and `QUALIAKIT_TEST_VOCAB_PATH`.
The verifier runs `ModelRuntime` to compare the production tokenizer and
model wrapper with the independent reference.

[Models/current/Golden](../Models/current/Golden) contains the original
corpus, outputs and reports. The archived manifest records the original
directory. The live manifest points to the new location. The verifier checks
the original snapshot hash before accepting that path change. For generation
in a new, unpublished directory, supply the reviewed input with
`--corpus-path`. Published data is read-only.

[checksums.json](../Models/current/checksums.json) lists the current file
hashes. The historical calibration and verification records identify an older
Swift harness. They cannot certify the current build. Protected verification
requires fresh calibration and evidence for the current sources.
