cmake_minimum_required (VERSION 3.20)
project (path_max)

include_directories (${CMAKE_SOURCE_DIR})

set (locale_SOURCE_FILES main.cpp)

add_executable (path_max ${locale_SOURCE_FILES})
