foreach(test_name basic ethereum_client)
    add_executable(${test_name}_tests src/${test_name}.cpp)

    target_link_libraries(
      ${test_name}_tests
      PRIVATE
        Catch2::Catch2WithMain
        ${CMAKE_PROJECT_NAME}
        cpr::cpr
    )
    target_include_directories(
        ${test_name}_tests
        PRIVATE
        ${PROJECT_SOURCE_DIR}/src
    )

    add_test(
    NAME
      ${test_name}
    COMMAND
      ${test_name}_tests
    )
endforeach()
