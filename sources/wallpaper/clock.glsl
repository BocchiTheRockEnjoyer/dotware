// The clock in the dots, for over.frag and flock.vert: 25 cells wide and 7 high, two digits, a colon and two digits.
// They have "digits" in their uniforms: the four, or 10 for none.
const int ROWS[70] = int[70](     // each digit's seven rows, five bits each
    14, 17, 19, 21, 25, 17, 14,
    4, 12, 4, 4, 4, 4, 14,
    14, 17, 1, 2, 4, 8, 31,
    31, 2, 4, 2, 1, 17, 14,
    2, 6, 10, 18, 31, 2, 2,
    31, 16, 30, 1, 1, 17, 14,
    6, 8, 16, 30, 17, 17, 14,
    31, 1, 2, 4, 8, 8, 8,
    14, 17, 17, 14, 17, 17, 14,
    14, 17, 17, 15, 1, 2, 12);
bool on(int n, int x, int y) { return n < 10 && x >= 0 && x < 5 && ((ROWS[n * 7 + y] >> (4 - x)) & 1) == 1; }
#ifndef DIGITS_ONLY
const int START[4] = int[4](0, 6, 14, 20);
int digit(int which) { return int(digits[which] + 0.5); }
bool lit(ivec2 c) {
    if (c.y < 0 || c.y > 6) return false;
    if (c.x == 12) return c.y == 2 || c.y == 4;
    int which = c.x < 6 ? 0 : c.x < 12 ? 1 : c.x < 20 ? 2 : 3;
    return on(digit(which), c.x - START[which], c.y);
}
#endif
