cmake_minimum_required (VERSION 3.20)
project (aio_example)

set (SOURCE_FILES aio_example.cpp)
add_executable (aio_example ${SOURCE_FILES})
target_link_libraries (aio_example rt)
