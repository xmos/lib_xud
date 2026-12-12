lib_xud tests
=============

The tests run ``lib_xud`` in the simulator against a Python model of a USB
host and PHY, using ``test_support``. They need the XTC Tools environment and
a Python virtual environment.

Set up
......

From this directory, inside a virtual environment::

    python -m pip install -r requirements.txt

``test_params.json`` gives the parameters each test runs with: the values for
each test level, the values individual tests replace, the combinations to
leave out and the name of a build configuration. The test bench parametrizes
the tests from it with ``Pyxsim.TestParams``, and CMake declares one build
configuration for each combination from it, so a parameter is only written
there. The ``test_support`` documentation describes the file.

The core frequency selects the XN file, so configure one build directory for
each frequency the tests use::

    cmake -G "Unix Makefiles" -B build_600 -DTEST_FREQ=600
    cmake -G "Unix Makefiles" -B build_800 -DTEST_FREQ=800

The applications are excluded from the default target, so nothing is compiled
at this point, nor by ``xmake -C build_600``. Each test builds the
configuration it is about to run, the first time it needs it.

Adding a test
.............

Add ``test_<name>.py`` and a directory ``test_<name>`` holding the application
and a ``CMakeLists.txt`` like those of the other tests; CMake finds the
directory itself. The test runs with the parameters of the test level. To give
it other values, add an entry for it under ``tests`` in ``test_params.json``.

``test_params.cmake`` is a copy of the file of that name in ``test_support``'s
``examples/test_params``. ``test_build_configs.py`` checks that it declares
the configurations the test bench runs.

Running
.......

To run all tests::

    pytest -n auto --testlevel=<level>

To run one test file::

    pytest -n auto --testlevel=<level> <test_name>.py

``<level>`` is ``smoke``, ``default`` or ``extended``, in increasing order of
the number of parameter combinations; the default is ``default``.
``--enabletracing`` writes instruction traces to ``logs``.
