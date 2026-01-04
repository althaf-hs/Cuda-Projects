// Mandelbrot set visualization but parallelized
#include <cstddef>
#include <cuda_runtime.h>
#include <fstream>
#include <iostream>
#include <stdio.h>

// templates for vectors and complex numbers in c++

template <typename T> struct vector3 {
  T x, y, z;

  // 1. Default Constructor (initializes to 0)
  __host__ __device__ vector3() : x(0), y(0), z(0) {}

  // 2. The Constructor we need (initializes to specific values)
  __host__ __device__ vector3(T x_in, T y_in, T z_in)
      : x(x_in), y(y_in), z(z_in) {} // <--- FILL IN THE BLANKS

  // 3. The Operator Overload (Now using the efficiency we learned!)
  __host__ __device__ vector3 operator+(const vector3 &other) const {
    return vector3(x + other.x, y + other.y, z + other.z);
  }
};

template <typename T> struct complex {
  T r, i; // real and imaginary component of the complex number

  // default constructor (identity element)
  __device__ complex() : r(0), i(0) {}

  // extra constructor for nontrivial complex elements
  __device__ complex(T real, T imaginary) : r(real), i(imaginary) {}

  // complex number operator overloading
  __device__ complex operator+(const complex &b) const {
    return complex(r + b.r, i + b.i);
  }
  __device__ complex
  operator*(const complex &b) const { // complex multiplication
    T real = (r * b.r) - (i * b.i);   // use typename for any data type
    T imaginary = ((r * b.i) + (b.r * i));
    return complex(real, imaginary);
  }
  __device__ T magnitude_sq() const { return (r * r) + (i * i); }
  // square of the complex number's magnitude since it's faster to compute
};

// helper functions
__device__ int iter_to_color(int iter, int max) {
  // convert interations to ccolor of pixel w/ max iteratiosn being black
  return 255 - (static_cast<float>(iter) / max) * 255;
}
template <typename T> __device__ int mandelloop(int max_iter, complex<T> C) {
  // main mandelbrot loop that will calculate iteations for a single pixel
  int iter = 0;
  complex<T> z = C;
  while (iter < max_iter && z.magnitude_sq() <= static_cast<T>(4.0)) {
    z = (z * z) + C;
    iter++;
  }
  return iter;
}

__device__ float xr(int x) { return -2 + (static_cast<float>(x) / 15360) * 3; }
__device__ float yi(int y) { return -1 + (static_cast<float>(y) / 15360) * 2; }

// main kernel for mandelbrot
__global__ void mandelbrainrot(int max, int width, vector3<int> *img)
/*pointer to ppm array to gloabl index into and store coord value*/ {
  /* figure out exactly what this kernel needs to run and
     how it will write to the ppm. current predictions are
     that since each thread has a pixel and we know where the pixel
     locations are in a ppm, we write that directly to that location
     in parallel? i wonder if thats a no-no or if that's okay.
     */
  int x = threadIdx.x + blockIdx.x * blockDim.x;
  int y = threadIdx.y + blockIdx.y * blockDim.y; // pixel indices of the ppm
  int i = y * width + x;                         // global memory index

  complex<float> coord(xr(x), yi(y)); // lerp to complex plane domain
  int iter = mandelloop(max, coord);  // calculate iterations of a given pixel
  vector3<int> pixel(                 // convert to rgb vector)
      static_cast<int>(iter_to_color(iter, max)), 7, 127);
  img[i] = pixel; // ppm data stored on vram at this point only memcpy left

  /* THE FOLLOWING IS FOR THE MAIN FUNCTION I"M JUST SLOW AND IT"S 5am, pls
     diregard this prob won't work anyway lol
     */
}

int main() {
  constexpr int max = 100;
  constexpr int len = 15360;

  size_t img_size = len * len * sizeof(vector3<int>);
  vector3<int> *ppm = new vector3<int>[(len * len)];
  vector3<int> *img;
  cudaMalloc(&img, img_size);

  dim3 threadsperblock(16, 16);
  int numblocsx = (len + (threadsperblock.x) - 1) / (threadsperblock.x);
  int numblocsy = (len + (threadsperblock.y) - 1) / (threadsperblock.y);
  dim3 numblocs(numblocsx, numblocsy);

  std::ofstream outFile("cudamandelbrot.ppm");
  outFile << "P3\n" << len << " " << len << "\n255\n";

  mandelbrainrot<<<numblocs, threadsperblock>>>(max, len, img);

  cudaMemcpy(ppm, img, img_size, cudaMemcpyDeviceToHost);

  for (int p = 0; p < (len * len); p++) {
    outFile << ppm[p].x << " " << ppm[p].y << " " << ppm[p].z << " ";
    outFile << "\n";
  }
}
