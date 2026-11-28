#!/bin/bash

# the path to the mixxxdj repository in github
mixxxdj_repo_path=https://github.com/mixxxdj/mixxx.git
# the sub-directory name for the mixxx source code
mixxxdj_source_dir=mixxxdj
# the sub-directory name for the basedir for the mixxx builds
mixxxdj_builds_dir=builds


##########
## vars ##
##########
input_regex='^[0-9]+$'
valid_version_regex='^[2-9]?+[.][5-9][0-9]?+$'
pf_format="%+4s | %-9s\n"

# these variables aren't functionally usefull here
# but just as a reminder that they are global
remote_branch_array=()
local_branch_array=()
builds_array=()

#######################
## support functions ##
#######################

# echoes colorized strings for echo
# @args $1 string to be colorized
# @args $2 color flag
colorize() {

  case $2 in

  "HIRED") # high intensity RED
    echo "\e[0;91m$1\e[0m"
    ;;

  "HIGREEN") # high intensity GREEN
    echo "\e[0;92m$1\e[0m"
    ;;
  
  "HIYELLOW") # high intensity yellow
    echo "\e[0;93m$1\e[0m"
    ;;

  "BHICYAN") # bold high intensity cyan
    echo "\e[1;96m$1\e[0m"
    ;;

esac
}

# echoes colorized strings for printf
# @args $1 string to be colorized
# @args $2 color flag
colorize_printf() {

  case $2 in
  "BHIGREEN") #bold green
    echo $(tput setaf 2 bold)$1$(tput sgr0)
    ;;

esac
}

# @args $1 - the name of the branch to update
update_branch() {

  update_local_branches_array

  has_branch=0
  for branch in ${local_branch_array[@]}
  do
    if [ $1 == $branch ]
    then
      has_branch=1
      break
    fi
  done

  if [ $has_branch -eq 1 ]
  then
    git -C $mixxxdj_source_dir checkout $1
  else
    git -C $mixxxdj_source_dir checkout -b $1 origin/$1
  fi
  
  git -C $mixxxdj_source_dir fetch
  git -C $mixxxdj_source_dir reset --hard origin/$1
  git -C $mixxxdj_source_dir pull
}

# updates source and builds
# @args $1 - the name of the branch to build
# @args $2 - menu function to go back to
build_mixxx() {

  update_branch $1

  # configure
  cmake -S $mixxxdj_source_dir -B $mixxxdj_builds_dir/$1 -DCMAKE_BUILD_TYPE=Release -DDEBUG_ASSERTIONS_FATAL=OFF

  # compile
  cmake --build $mixxxdj_builds_dir/$1 --target mixxx --parallel `nproc`

  # update_build_menu needs the branch name for the print
  if [ $2 == "update_build_menu" ]
  then
    $2 $1
  else
    $2
  fi
}

# delete a build basedir and print message
# @args $1 - the name of the build to delete
remove_build() {
  rm -rf $mixxxdj_builds_dir/$1
  echo -e "Removed build ""$(colorize "$1" "HIRED")"
}

# Check if the builds base directory is present.
# If not, assumes mixxx was never built on this machine
# and runs the buildenv script.
# The builds base directory is also created.
install_requirements() {
  has_builds=0

  for base_dir in */
  do
    if [ -d "$base_dir" ]
    then
      if [ "${base_dir%/*}" == $mixxxdj_builds_dir ]
      then
        has_builds=1
        break
      fi
    fi
  done

  if [ $has_builds -eq 0 ]
  then
    echo "No builds found. Assuming first run"
    echo "Installing environment requirements for building Mixxx"
    $mixxxdj_source_dir/tools/debian_buildenv.sh setup
    mkdir ./$mixxxdj_builds_dir
  fi
}

# check is the mixxxdj dir is present, clones mixxx if not
clone_mixxx() {
  is_source_present=0

  for base_dir in */
  do
    if [ -d "$base_dir" ]
    then
      if [ "${base_dir%/*}" == $mixxxdj_source_dir ]
      then
        is_source_present=1
        break
      fi
    fi
  done

  if [ $is_source_present -eq 0 ]
  then
     echo -e "Creating ""$(colorize "$mixxxdj_source_dir" "HIGREEN")"" repository"
     git clone $mixxxdj_repo_path $mixxxdj_source_dir
  fi
}

update_local_branches_array() {
  readarray -t local_branch_array_temp <<< $(git -C $mixxxdj_source_dir branch)
  local_branch_array=()

  # To remove "* " and "  " from the beggining of strings.
  for branch in "${local_branch_array_temp[@]}"
  do
    #echo "$branch"
    if [ "${branch:0:2}" == "* " ] || [ "${branch:0:2}" == "  " ]
    then
      local_branch_array+=(${branch:2})
    fi
  done
}

update_remote_branches_array() {
  # get array with subset of relevant mixxxdj repo branches
  readarray -t remote_branch_array_temp <<< $(git -C mixxxdj branch -r)
  remote_branch_array=()

  for ((i=0; i<${#remote_branch_array_temp[@]}; i++))
  do
    if [[ ${remote_branch_array_temp[i]} != *"HEAD"* ]] # skip HEAD
    then
      branch=${remote_branch_array_temp[i]#*/} # remove "origin/"
      
      if [[ $branch =~ $valid_version_regex ]] || [ $branch == "main" ] 
      then
        remote_branch_array+=($branch)
      fi
    fi
  done
}

update_builds_array() {
  builds_array=()

  for build in ./$mixxxdj_builds_dir/*
  do
    builds_array+=(${build##*/})
  done
}

# install git if not present
install_git() {
  if [ "$(dpkg-query -W -f='${Status}' git 2>/dev/null | grep -c "ok installed")" -eq 0 ]
  then
    echo "git not found. Installing git for managing Mixxx code versions"
    sudo apt-get install git
  fi
  
  if [ "$(dpkg-query -W -f='${Status}' git 2>/dev/null | grep -c "ok installed")" -eq 0 ]
  then
    echo -e "$(colorize " ---- git install failed ----" "BHICYAN")"
    echo " - Confirm you are a sudoer."
    echo " - Then update your system by running:"
    echo " -- 1) sudo apt-get update"
    echo " -- 2) sudo apt-get upgrade"
    echo " - Finally, run this script again."
    exit
  fi
}

###########
## menus ##
###########

update_build_menu() {

  selection=-1

  while [ $selection -lt 0 ] || [ $selection -gt 2 ] 
  do
    echo -e "---- $(colorize "Manage the $1 build" "HIYELLOW") ----"
    echo "   # | ----"
    echo "   0 | Back"
    echo "   1 | Update $1"
    echo "   2 | Delete $1"

    echo "Select a #" 
    read -n1 -s selection
    echo ""

    if ! [[ $selection =~ $input_regex ]]
    then
      selection=-1
    fi
  done
  
  if [ $selection -eq 0 ]
  then 
    manage_builds_menu
  elif [ $selection -eq 1 ]
  then
    build_mixxx $1 update_build_menu
  elif [ $selection -eq 2 ]
  then
    remove_build $1
    manage_builds_menu
  fi
}

manage_builds_menu() {
 
  update_remote_branches_array
  update_builds_array
  
  selection=-1

  while [ $selection -lt 0 ] || [ $selection -gt ${#remote_branch_array[@]} ] 
  do
    echo -e "---- $(colorize "Select Version to Build, Update or Delete" "HIYELLOW") ----"
    index=0
    printf "${pf_format}" "#" "----"
    printf "${pf_format}" $index "Back"
    index=$((index+1))
    for ((i=0; i<"${#remote_branch_array[@]}"; i++))
    do
      remote_branch=${remote_branch_array[i]}
      
      for build in ${builds_array[@]}
      do
        if [ $build == $remote_branch ]
        then
          printf "${pf_format}" $index "$(colorize_printf $remote_branch "BHIGREEN")"
          index=$((index+1))
          continue 2
        fi
      done

      printf "${pf_format}" $index $remote_branch
      index=$((index+1))
    done

    echo "Select a # and press enter" 
    read -n${#index} selection
    echo ""

    if ! [[ $selection =~ $input_regex ]]
    then
      selection=-1
    fi
  done
  
  if [ $selection -eq 0 ]
  then
    start_menu
  else
    selected=${remote_branch_array[selection-1]}
    is_built=0
    for build in ${builds_array[@]}
    do
      if [ $build == $selected ]
      then
        is_built=1
        break
      fi
    done
 
    if [ $is_built -eq 0 ]
    then
      build_mixxx $selected manage_builds_menu
    else
      update_build_menu $selected
    fi
  fi
}

# select a version to run
run_mixxx_menu() {

  update_remote_branches_array
  update_builds_array
  
  selection=-1

  while [ $selection -lt 0 ] || [ $selection -gt ${#remote_branch_array[@]} ] 
  do
    echo -e "---- $(colorize "Select Version to Run or Build" "HIYELLOW") ----"
    index=0
    printf "${pf_format}" "#" "----"
    printf "${pf_format}" $index "Back"
    index=$((index+1))
    for ((i=0; i<"${#remote_branch_array[@]}"; i++))
    do
      remote_branch=${remote_branch_array[i]}
      
      for build in ${builds_array[@]}
      do
        if [ $build == $remote_branch ]
        then
          printf "${pf_format}" $index "$(colorize_printf $remote_branch "BHIGREEN")"
          index=$((index+1))
          continue 2
        fi
      done

      printf "${pf_format}" $index $remote_branch
      index=$((index+1))
    done

    echo "Select a # and press enter" 
    read -n${#index} selection
    echo ""

    if ! [[ $selection =~ $input_regex ]]
    then
      selection=-1
    fi
  done

  if [ $selection -eq 0 ]
  then
    start_menu
  else
    selected=${remote_branch_array[selection-1]}
    is_built=0
    for build in ${builds_array[@]}
    do
      if [ $build == $selected ]
      then
        is_built=1
        break
      fi
    done
 
    if [ $is_built -eq 0 ]
    then
      build_mixxx $selected
    fi
    $mixxxdj_builds_dir/$selected/mixxx
  fi
}

# the initial menu
start_menu() {
  
  selection=-1
  while [ $selection -lt 0 ] || [ $selection -gt 2 ] 
  do
    echo -e "---- $(colorize "Start" "HIYELLOW") ----"
    echo "   # | ----"
    echo "   0 | Exit"
    echo "   1 | Run Mixxx"
    echo "   2 | Manage Builds"

    echo "Select a #"
    read -n1 -s selection
    
    if ! [[ $selection =~ $input_regex ]]
    then
      selection=-1
    fi
  done

  if [ $selection -eq 0 ]
  then 
    exit 1
  elif [ $selection -eq 1 ]
  then
    run_mixxx_menu
  elif [ $selection -eq 2 ]
  then
    manage_builds_menu
  fi
}

start() {

# request git install if necessary
install_git

# look for mixxx source dir, clone if not present
clone_mixxx

# look for builds, if none present run requirements script
install_requirements

# show start menu
start_menu
}

# start the program
start
