# Run from piper's source dir (FetchContent PATCH_COMMAND).
# piper-phonemize downloads ONNX Runtime from GitHub releases, which no longer
# works. Hand it a copy we fetched ourselves through its ONNXRUNTIME_DIR option.
file(READ CMakeLists.txt content)
set(needle "CMAKE_ARGS -DCMAKE_INSTALL_PREFIX:PATH=\${PIPER_PHONEMIZE_DIR}")
string(FIND "${content}" "ONNXRUNTIME_DIR" already)
if(already EQUAL -1)
  string(FIND "${content}" "${needle}" pos)
  if(pos EQUAL -1)
    message(FATAL_ERROR "patch_piper.cmake: expected line not found in piper's CMakeLists.txt")
  endif()
  string(REPLACE "${needle}" "${needle} -DONNXRUNTIME_DIR:PATH=${ONNX_DIR}" content "${content}")
  file(WRITE CMakeLists.txt "${content}")
endif()
