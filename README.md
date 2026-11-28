# build_mixxx_basic

**build_mixxx_basic.sh** is a small interactive bash program that hopes to help people try Mixxx's
different versions without the need to install.

Download Link (Right Click + Save Link As...):
- [build_mixxx_basic.sh](https://raw.githubusercontent.com/josefveiga/build_mixxx_basic/main/build_mixxx_basic.sh)


You can use this while having mixxx installed. This won't interfere with your instalation (but backup mixxx settings folder).

You can also use this program to launch mixxx, or alternatively just build it, and then later launch mixxx directly using the executables that are inside the builds directory.
Example:
 - [basedir]/builds/2.6/mixxx

It basically provides a simple interface to navigate the mixxxdj official repository in github,
in order to build different mixxx versions using the source code from several select branches.

Notes:
- Only versions 2.5 or newer will be available. Currently, only 2.5, 2.6 and 2.7 (main) are available.
- Future versions will show up in the program's list when they are created in the mixxxdj official repository.
- The most recent version is always called "main".
- It is generally advised to backup your mixxx seetings directory, especially if you are building
from main.

## Getting Started

- Create a directory and move ``build_mixx_basic.sh`` there.
- ``chmod +x build_mixx_basic.sh`` -  make it executable.
- ``./build_mixx_basic.sh`` - to run the program.
- The program automatically starts by:
     - installing git for version control (only if necessary).
     - creating a local repository by cloning the mixxxdj repository.
     - prepare the build environment by running the mixxxdj supplied build environment 
     configuration script (if the "builds" directory wasn't created yet).
- This initial configuration requires ``sudo`` because of:
    - git install
    - the mixxxdj buildenv configuration script 

## Navigation

The navigation is simple, there are only 2 main paths:

![alt text](start_menu.png "The Start Menu")

- This is what you'd see if you picked "1 | Run Mixxx", and you had previously built 2.6:

![alt text](run_menu_with_2.6_built.png "The Run Menu")

- In this situation, for example:
     - if you pick "2 | 2.6" -- mixxx 2.6 will start (since it is green because it was previously built)
     - if you pick "3 | main" -- the program will build 2.7 and start mixxx 2.7

Alternatively, if you had picked "2 | Manage Builds" in the Start Menu, you get to the Manage Builds menu:

![alt text](manage_menu_2.6_built.png "The Manage Builds Menu")

- Here if you'd pick "1 | 2.5", the program will start building mixxx version 2.5 (same as before)
- But if you pick "2 | 2.6", since it is already built, you can now:

![alt text](manage_2.6.png "Manage a Specific Build")

- "1 | Update build" will get the most recent code for that version and rebuild.
- "2 | Delete build" just deletes this build's subdirectory.