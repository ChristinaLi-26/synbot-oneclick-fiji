# synbot-oneclick-fiji

Helpers that make the [Syn_Bot](https://github.com/) synapse-colocalization macro for Fiji/ImageJ run **in one click on a whole experiment folder** (confocal `.lif` files organised by brain region).

| File | Purpose |
|---|---|
| `fiji/Prepare_SynBot_Input.ijm` | Pick an experiment folder, convert LIF→TIFF with Bio-Formats, rename into Syn_Bot input folders (`<region>_<sample>`). |
| `fiji/OneClick_wrapper.ijm` | Excerpt: fixed analysis settings + folder walker/naming code to paste into the Syn_Bot macro, so only the threshold confirmation stays manual. |
| `python/circle_colocalization.py` | The circle-approximation geometry (r = √(A/π), colocalized if d < r₁ + r₂) in NumPy, with a Monte-Carlo check of the overlap-area formula. |

Fixed settings used: 2-channel RG colocalization, rolling ball 30 px, Gaussian σ = 0.57, manual threshold (Otsu-dark start), whole-image ROI, circular approximation, minimum puncta 4 px.

Syn_Bot itself (Savage, Ramirez, Wang) is third-party and is **not** included; install it and respect its licence. `OneClick_wrapper.ijm` is not standalone.
