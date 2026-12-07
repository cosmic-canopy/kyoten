# Third-party notices

`@kyoten/physics_jolt` is licensed MIT OR Apache-2.0 (`LICENSE-MIT`, `LICENSE-APACHE` at kyoten's root). This file
holds the notices of other people's code that a program built on it contains, which travel with every copy of that
program.

- **Jolt Physics and joltc**, through `@kama/jolt`, which builds both from source into every program that reaches it:
  a game naming `physics_jolt::Jolt` as its backend contains them, so its documentation carries both notices below, as
  each licence asks. Each text is the project's `LICENSE` at the commit `@kama/jolt` vendors, verbatim (its
  `third_party/VENDORED.md` and `THIRD-PARTY-NOTICES.md`).
- **musl's math functions**, through `reproducible-float`, which this package declares as kyoten does: their notices
  are kyoten's (`engine/THIRD-PARTY-NOTICES.md`), which every program built on kyoten carries already.

## Jolt Physics

Jolt Physics v5.6.0, [`jrouwe/JoltPhysics` `e77f175`](https://github.com/jrouwe/JoltPhysics/tree/e77f175595e64cb44218cc9d9d56fc365ad0e36a),
vendored in `@kama/jolt`'s `third_party/JoltPhysics/`.

```
Copyright 2021 Jorrit Rouwe

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```

## joltc

joltc, Jolt's C API, [`amerkoleci/joltc` `886e088`](https://github.com/amerkoleci/joltc/tree/886e088675bae3a086f8318c7803f8ee962c2f2c),
vendored in `@kama/jolt`'s `third_party/joltc/`.

```
MIT License

Copyright (c) Amer Koleci and Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
