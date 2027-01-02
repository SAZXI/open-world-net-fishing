# Shoreline mechanics and Lab 11 scope

## Physical framework

- Open-water parcels orbit as wave phases travel. The crest speed and the group speed that carries wave energy can differ. Superposition creates changing crest and trough patterns.
- As waves enter shallower water, their speed and wavelength generally decrease. Shoaling can increase height before instability and dissipation limit it.
- Refraction turns wave fronts as depth varies. Diffraction spreads wave energy around obstructions. Reflection returns energy from hard boundaries.
- Breaking depends on local steepness and depth. Spilling releases energy down the face, plunging curls over, surging runs up a steep beach, and collapsing fails mainly at the lower face. Peeling describes breaking progressing along a crest.
- Breaking transfers shoreward momentum. Setup and setdown are changes in mean water level. Swash and backwash are the uprush and return on the beach.
- Obliquely breaking waves can drive longshore currents and sediment drift. Rip currents are concentrated offshore flows. Undertow is a broader subsurface return flow. These processes are distinct.

## References

- [MIT surface gravity waves](https://ocw.mit.edu/courses/12-802-wave-motion-in-the-ocean-and-the-atmosphere-spring-2008/fca533a5edb5f5d3e975ec4c2e63019f_MIT12_802S08_lec03.pdf)
- [USACE coastal modeling system](https://www.erdc.usace.army.mil/Media/Fact-Sheets/Fact-Sheet-Article-View/Article/484188/coastal-modeling-system/)
- [NOAA longshore currents](https://oceanservice.noaa.gov/education/tutorial_currents/03coastal2.html)
- [USGS water levels and swash](https://www.usgs.gov/centers/spcmsc/science/lets-get-technical-water-levels)

The links were supplied with the request. Direct retrieval was unavailable because the environment could not resolve the external hosts. The distinctions above are conceptual, not a fresh review of those documents.

## Implementation boundary

Lab 11 tests a stylized height envelope, a small crest harmonic and phase-driven Lab 10 swash. The depth profile is a test parameter. It is not surveyed bathymetry. The conservative height/depth cap is 0.65. Offshore wave parameters remain unchanged. No phase compression is used in this pass.

Diffraction, reflection, alternate breaker types, physical setup/setdown, longshore and rip currents, undertow, foam, materials and buoyancy remain future work. The candidate does not solve fluid momentum or mass conservation.
