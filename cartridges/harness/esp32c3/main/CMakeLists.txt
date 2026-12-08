idf_component_register(SRCS "harness_main.c" "user_harness.c" "user_func.S" INCLUDE_DIRS ".")
# the user's test program defines main(); rename it so app_main can call it
set_source_files_properties(user_harness.c PROPERTIES COMPILE_DEFINITIONS "main=user_main")
