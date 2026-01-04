#include <fstream> //file handling helper
#include <iostream>

template <typename T> struct vector3 {
  T x, y, z;

  // 1. Default Constructor (initializes to 0)
  vector3() : x(0), y(0), z(0) {}

  // 2. The Constructor we need (initializes to specific values)
  vector3(T x_in, T y_in, T z_in)
      : x(x_in), y(y_in), z(z_in) {} // <--- FILL IN THE BLANKS

  // 3. The Operator Overload (Now using the efficiency we learned!)
  vector3 operator+(const vector3 &other) const {
    return vector3(x + other.x, y + other.y, z + other.z);
  }
};

template <typename T> struct complex {
  T r, i; // real and imaginary component of the complex number

  // default constructor (identity element)
  complex() : r(0), i(0) {}

  // extra constructor for nontrivial complex elements
  complex(T real, T imaginary) : r(real), i(imaginary) {}

  // complex number operator overloading
  complex operator+(const complex &b) const {
    return complex(r + b.r, i + b.i);
  }
  complex operator*(const complex &b) const { // complex multiplication
    T real = (r * b.r) - (i * b.i);           // use typename for any data type
    T imaginary = ((r * b.i) + (b.r * i));
    return complex(real, imaginary);
  }
  T magnitude_sq() const { return (r * r) + (i * i); }
  // square of the complex number's magnitude since it's faster to compute
};

int iter_to_color(int iter, int max_iter) {
  // convert iteration count to color with black being max iterations
  return 255 - (static_cast<float>(iter) / max_iter) * 255;
}

template <typename T> int mandelloop(int max_iter, complex<T> C) {
  // main mandelbrot loop that will calculate iteations for a single pixel
  int iter = 0;
  complex<T> z = C;
  while (iter < max_iter && z.magnitude_sq() <= static_cast<T>(4.0)) {
    z = (z * z) + C;
    iter++;
  }
  return iter;
}

float xr(int x) { return -2 + (static_cast<float>(x) / 800) * 3; }
float yi(int y) { return -1 + (static_cast<float>(y) / 800) * 2; }

int main() {
  constexpr int max_iter = 100;
  constexpr int len = 800;

  // open fiel I think?
  std::ofstream outFile("mandelbrot.ppm");

  outFile << "P3\n" << len << " " << len << "\n255\n";

  for (int y = 0; y < len; y++) {
    for (int x = 0; x < len; x++) {
      complex<float> c(xr(x), yi(y)); // coordinate on complex plane
      int iter =
          mandelloop(max_iter, c); // return how closely bound the point is
      vector3<int> pixel(          // convert iter value above to a rgb vector
          static_cast<int>(iter_to_color(iter, max_iter)), 12,
          117); // double check static cast and return of func
      outFile << pixel.x << " " << pixel.y << " " << pixel.z << " ";
      outFile << "\n";
    }
  }
  return 0; // I think this is all I needa do and it should output a ppm file
            // with the mandelbrot set visualized but evil and red
}
