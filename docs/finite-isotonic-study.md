# Finite weighted isotonic integer study

This isolated native ActionScript study minimizes the sum of weighted squared deviations from a finite abstract integer observation sequence, subject to nondecreasing output labels in a declared integer interval. It is separate from the production Cassowary layout and does not read scene or real-world data.

Domain: 1 to 12 observations in [-8,8], weights 1 to 4, output labels in an inclusive subinterval of [-8,8]. Each suffix cell at (position,minimum label) contains the exact optimal cost and the number of all attaining labelled words. Scanning possible first labels in descending order forms the running minimum and sums tied counts, giving O(nw) states and arithmetic transitions rather than O(nw²), where w is the output alphabet width. Costs and counts are integers below 2^53. Invalid dimensions return null.

The pinned existing native compiler gate now additionally runs a separate literal oracle which enumerates 13,530 complete feasible outputs over 240 synthetic instances, including 37 ties. Six independent descending pairs give 64 optima with exact cost 6. Upcoming milestones: lexicographic rank/unrank and per-position support, detached verification, reproducible isolated source package. No operational layout claim.
