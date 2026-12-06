Omashell Project

Omashell project is a fan-made extraction of the Omarchy shell as a standalone package to bring the Omarchy experience to vanilla arch and other distros

The objetive is to create a downloadable package named omashell (through a curl installer) that recreates the shell features of Omarchy.

Scope:

The scope of this project is to recreate the runtime of the quickshell configuration that omarchy uses, toguether with its widgets, plugins, etc.

However, this project will will leave parts of the quickshell runtime of omarchy that deal with non-main shell configuration optional during the instalation process such as app preinstalls. 

We will consider preinstall, apps that are deleted/downloaded when you use the Remove/Preinstalls and Install/Preinstalls from the shell. You should be able to install the omarchy preinstalls inside the shell, but the shell itself will not bundle this apps.

As for the system utilities apps specificly, it should let you chose in the installer what system utilities from omarchy you want to implement into your system such as but not limited to: filo (file manager), foot (terminal emulator), chrome (browser), omacalc (calculator), omacut (simple video editor), etc.

We will also leave the session manager optional to any user installing it.

Exception:
The shell will not manage updates, instead, it will make the updated button wimply update the system according to the system used (so pacman -Syu for arch and other for other distros) This will be the exception to the rule of never modifying original files, to make this work



Philosophy:

In this project we will attempt to never modify the original omarchy code, instead, create a wrapper around the existing code and make it a standalone package that can be easely installed and removed.

This is a fan-made exatrction, this should be stated in the repo, readme and TUI installer.




