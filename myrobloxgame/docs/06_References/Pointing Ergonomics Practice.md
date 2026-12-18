# Pointing Ergonomics Practice

## Model a pointing task

Fitts’s law describes a speed–accuracy relationship for aimed movement. In the Shannon formulation, the index of difficulty is `log2(1 + D/W)`, where D is movement distance and W is target width along the approach direction. A fitted model uses `MT = a + b × ID`. The coefficients depend on the task and input conditions.

For a target 240 units away, widths of 24 and 48 give about 3.46 and 2.58 bits respectively. This suggests a lower difficulty for the wider target under the model. It does not establish a time saving or error rate.

The nominal width in this example is the designed target size. Researchers can estimate effective width from endpoint variability under specified assumptions. MacKenzie discusses a method using 4.133 times the standard deviation of endpoints. The direction and distribution of measurements matter. A rectangular target approached from different angles needs additional care.

The script also demonstrates this estimate with fictional signed endpoint offsets projected onto one movement axis. It uses the sample standard deviation and reports the mean offset separately to expose systematic bias. Identical endpoints give zero spread and cannot support a useful effective difficulty estimate. Small samples and non-normal distributions limit interpretation.

## Work with observations

Run `node assets/ui_ux_study/research/pointing-study.cjs`. The data are fictional. The script fits a line to condition means with equal weight and includes the time to the first selection for both hits and misses. It reports misses separately. The fit is descriptive and has no uncertainty estimate. It should not be transferred to a different device or population.

Change the sample widths and compare the difficulty values. Then imagine the wider target overlaps an adjacent action. Explain why a lower index alone cannot settle the design decision.

## Practice a study

1. Choose a harmless task such as selecting a fish row. Define the start position, target dimensions, selection method and the instant the trial ends.
2. Vary distance and width across conditions. Keep labels and other layout factors consistent. Counterbalance order and allow practice.
3. Record time, first-selection accuracy, device and approach direction. Preserve misses. Examine the speed–accuracy tradeoff and individual variation before interpreting a fit.
4. For touch, examine reach and finger occlusion on physical devices. For controller input, evaluate focus order and navigation steps separately. A pointer model does not describe every input method.
5. Test the complete task after changing targets. Check neighboring controls, accidental activation and whether users can recover.

## Research source

I. Scott MacKenzie’s 1992 paper [Fitts’ Law as a Research and Design Tool in Human-Computer Interaction](https://www.yorku.ca/mack/hci1992.html) examines the Shannon formulation, effective width, approach angle and sources of variation across studies. Its discussion of device comparisons explains why coefficients from unrelated studies can be misleading.
