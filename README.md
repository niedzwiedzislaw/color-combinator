A combinator that can transform HSV, OKCLH, and HSLuv color spaces into RGB

Demonstration of scrolling through the spectrum in various color spaces. See how blue gets visibly darker in HSV.
![Demo](https://github.com/user-attachments/assets/d5df8e62-d98b-476b-b194-3da0392b8392)

Overview
=====

This is a new combinator for Factorio. It is researched together with lamp, costs the same in time and resources as arithmetic combinator. It's purpose is mainly to translate color from various color spaces into RGB.

## Why this mod was created?

I often add lamps to indicate how full a container is. I like red for empty and green for full. Doing this in RGB requires separate calculations for R and G: starting from red, i have to first increase green, only then start decreasing red... A lot of extra combinators for one status lamp. Doing this in other color spaces can be easier. So I made this combinator.

## How are those new color spaces easier to work with than RGB?

Mainly because color transitions depend only on single variable which determines color - hue. Going from red to green now takes changing only a single color component from 0 to 120 in HSV. All other color components stay constant.

## Why so many color spaces?

### HSV

I believe this is the most common one (maybe together with HSL). Also, this color space transition to RGB is computationally cheapest.

### HSLuv

Problem with HSV is that when *value* component stays the same, colors across spectrum have different perceived brightness. It is aesthetically disturbing for me. This color space is much better at keeping color brightness similar while hue is changing.

### OKLCH

This is technically even more accurate than HSLuv but has quirks of its own. Mainly that not all values produce colors that are possible to render in monitor's sRGB color space. Good side of this is that it actually emphasizes limitations of digital devices. Bad thing is that it's more difficult to use and requires extra calculations to manage those *out of bound* values. Here, for such values *chroma* component is modified.
