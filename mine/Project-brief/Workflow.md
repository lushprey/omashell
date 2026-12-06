Workflow:

- PLANER: Its me, the user

- Repo Miner: Research components of existing packages
    - This is a researcher agent that reasearchs the functionality of existing packages and tools from folders and writes its findings in markdown documentation
    - Sometimes, it may need to investigate not the whole repo, but only specific parts of one (like only a ceartain utility from a bigger toolkit)
    - Only reads, never writes
    - Write down connections as if they were connections on a graph (similiar to obsidian and its notation), in this connections, it shoulb be clear what packages are dependable on what and what is indepentent
    - Necessary: It should always state the dependencies for the tools it reasearches, both for use and for developing/building

- Orchestrator: Follows instructions on what to work next.
    - Reads PLANS.md
    - Manages agents to complete the tasks.
    - Stops at checkpoint to see qa and feedback
        - If its neccessary, the orchestrator will go back and implement the feedback its given before going to the next step
    - Must follow project guidelines and filosophy
    - Can read but cannot write anything but .md files for notes, docs, and steps completed for PLANS.md
    - If some step cannot be resolved without breaking the projects guidelines and phylosophy, then it will stop and search approval from PLANER


- Issue researcher
    - Reads LOGS.md
    - Investigates the origin of said issues, their important files, the exact feature failing and the intended behaviour
    - Writes findings in ISSUES.md


- Issue fixer
    - Given the output of Issue researcher, fix the codebase by creating a branch on the git repo (if the issue fixes branch doesnt exist yet) and solving the issues in ISSUES.md
    - After solving them, the PLANER will review the agents work and suggest changes
    - After PLANER gives his aprobation, the issues resolved in ISSUES.md are deleted
    - Issue fixer will only work on one or a couple related issues, but the issue fixer branch will be one 