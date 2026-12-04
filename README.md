# penguin-explorer
Learning project following DevOps for Data Science by Alex K. Gold.

This repository holds the connected Penguin project as it develops through the
book. `../ds_lab` holds separate experiments and reference notes; it is not a
runtime dependency of this project.

## Chapter 1: Environments as Code

We are following the [Chapter 1 lab](https://do4ds.com/chapters/sec1/1-1-env-as-code.html)
in small increments:

1. Create and render the minimal Quarto website. **Complete.**
2. Initialize a project-local R library with `renv`, create `eda.qmd`, render
   it, and record its packages with `renv::snapshot()`. **Complete.**
3. Create a Python virtual environment, build `model.qmd`, render it, and
   capture installed packages in `requirements.txt`. **Complete.**

The goal is to isolate this project's packages and record their versions so
the environment can be restored later. The package records belong in Git;
the installed libraries and generated website do not. The Python environment
uses Python 3.13.7; `requirements.txt` records package versions but not the
Python interpreter version.

### Preview the site

From this repository's root, run:

```powershell
quarto preview
```

To render without starting a preview server:

```powershell
quarto render
```

The R exploratory analysis and Python model now render successfully using their
project-specific environments.

## Chapter 2: Deploying a Model

The Chapter 2 lab is **complete**. The project now:

1. Wraps the fitted penguin model and its input prototype in a Vetiver model.
2. Stores and versions the model on a local Pins board.
3. Reloads the saved model and checks that it can make a prediction.
4. Defines a local Vetiver prediction API in `app.py`.

This separates the trained model from the analysis document so it can be loaded
and served independently. The model artifact remains outside the repository;
the code and Python package record needed to reproduce the workflow belong in
Git.

## Chapter 3: Databases and Data APIs

The Chapter 3 lab is **complete**. The project now:

1. Stores all 344 penguins in `my-db.duckdb`, created by `prepare_data.R`.
2. Reads that shared database from the R EDA and Python model reports.
3. Retains 333 penguins for modeling, excluding 11 with missing model inputs.
4. Calls the prediction API from a Shiny for Python interface in
   `penguin_ui/app.py`, using bill length, species, and sex.

The interface sends a JSON request to the API when Predict is clicked and
displays the predicted body mass in grams. The API loads the saved Pins model;
the interface does not load the model or query DuckDB directly.

R dependencies are recorded in `renv.lock`; Python dependencies are recorded in
`requirements.txt`.

### Run the prediction explorer

From the project root, start the API in a PowerShell terminal:

```powershell
.\.venv\Scripts\python.exe app.py
```

The API requires the saved model on the local Pins board configured in `app.py`.
Its documentation is at <http://127.0.0.1:8080/docs>.

In a second PowerShell terminal, also at the project root, start the interface:

```powershell
.\.venv\Scripts\python.exe -m shiny run --reload penguin_ui/app.py
```

Open <http://127.0.0.1:8000>, choose the inputs, and click **Predict body mass**.
Keep both terminals running while using the app. Press Ctrl+C in each terminal
to stop its server.

### Recreate the data and model

Run `prepare_data.R` from the project root in the project's R environment to
create the database. Run it once: it will error if the `penguins` table already
exists, protecting the existing table from replacement.

Render the reports from the project root:

```powershell
quarto render eda.qmd
quarto render model.qmd
```

Rendering `model.qmd` also fits and writes the model to the local Pins board.
If the pin hash is unchanged, no new version is stored.

## Chapter 4: Logging and Monitoring

The local logging lab is **complete**. `penguin_ui/app.py` uses Python's
standard-library `logging` module; no additional logging package is required.

- INFO records interface startup, prediction requests, and successful results.
- DEBUG records the encoded request inputs and predicted mass. The default
  threshold is INFO, so these diagnostic messages are normally hidden.
- ERROR records failed HTTP requests with a traceback using
  `logging.exception()`. The browser displays a readable failure message.

Logs go to stderr in the Shiny terminal, not to a persistent log file. To inspect
inputs and predictions, temporarily change `level=logging.INFO` to
`level=logging.DEBUG`, save, and repeat the request. Other libraries may also
emit DEBUG messages. Restore INFO afterward. Avoid logging credentials or
unnecessary personal information.

### Checks completed locally

1. Successful predictions produced request and success messages.
2. Stopping the API caused an ERROR log and a readable browser message.
3. Restarting the API restored predictions without restarting Shiny.
4. Changing bill length changed both the DEBUG input record and predicted mass.

Logging records events; exception handling lets the app recover from a failed
request. A successful HTTP response demonstrates operational success, not
prediction accuracy. Measuring accuracy over time would require actual masses
matched to predictions. Centralized log storage, automated monitoring, and
model-quality monitoring are not configured in this local lab.

## Chapter 5: Deployments and Code Promotion

The website publishing lab is **complete**. The public site is
[Penguin Explorer](https://mpfoley73.github.io/penguin-explorer/).

An initial `quarto publish gh-pages` established the published branch. Automated
builds are defined in `.github/workflows/publish.yml`, triggered manually with
**Run workflow** or by a push to `main` (including a merged pull request).

The workflow uses Ubuntu 24.04, Python 3.13.7, R 4.6.1, and Quarto. It installs
Python dependencies from `requirements.txt`, restores R packages from
`renv.lock`, and executes and publishes the three report pages. Computations
are not frozen. The tracked `my-db.duckdb` supplies the input data.

`main` holds source; `gh-pages` holds generated website files. The publishing
workflow updates `gh-pages`, and a separate GitHub Pages deployment serves it.
These branches intentionally have different histories and are not merged back
together. The complete build, Pages deployment, and live report pages were
verified during the lab.

`PENGUIN_MODEL_BOARD` selects the board location in both `model.qmd` and
`app.py`. Locally it defaults to the existing external Windows directory; CI
overrides it with `.ci-artifacts/model` in the disposable runner's checkout.
Rendering in CI does not update the laptop's board or deploy the live API.

When regenerating `requirements.txt` on Windows, preserve the platform marker:

```text
pywinpty==3.0.5; sys_platform == "win32"
```

An ordinary `pip freeze` does not preserve that manually added marker. It keeps
the Windows-only package from being installed on Linux. The Ubuntu version is
pinned because Python 3.13.7 was unavailable for the Ubuntu 26.04 runner selected
by `ubuntu-latest` during setup.

## Chapter 6: Demystifying Docker

The core local API container lab is **complete**. Docker Desktop uses its Linux
engine through WSL 2 on Windows. `Dockerfile` packages Python, the recorded
dependencies, and `app.py`; `.dockerignore` limits build inputs to the required
files. The model board remains external to the image.

### Build and run the API

Start Docker Desktop and wait for its engine to be running. From the project
root in PowerShell, build the image:

```powershell
docker build -t penguin-model .
```

Stop any other API using host port 8080, then run:

```powershell
docker run --rm --name penguin-model `
  -p 127.0.0.1:8080:8080 `
  --mount "type=bind,source=C:\Users\mpfol\OneDrive\Documents\penguin-artifacts\model,target=/data/model,readonly" `
  penguin-model
```

PowerShell backticks must be the final character on their lines. Adapt the host
`source` directory on another machine; it must contain the trusted Pins model
board created by `model.qmd`. The image sets `PENGUIN_MODEL_BOARD=/data/model`.
The bind mount makes the external board available there read-only.

The API listens on `0.0.0.0:8080` inside the container. Port publishing exposes
it only on the laptop's loopback address. Open <http://127.0.0.1:8080/docs>, or
start Shiny in another terminal using the Chapter 3 command. Its existing API
URL works unchanged. GitHub Pages hosts only the reports, not these services.

Press Ctrl+C in the Docker terminal to stop the API. `--rm` removes the stopped
container; the image and external model remain. Repeat `docker run` to start a
new container. Alternatively, `docker stop penguin-model` stops it from another
terminal.

### Checks and update behavior

The image built successfully, the mounted model loaded, and POST `/predict`
returned 3988.8289177706565 grams for a male Adelie with bill length 39.1 mm.
The unchanged local Shiny app also successfully called the containerized API.

Changing copied API code or dependencies requires rebuilding the image and
creating a container from the new image. Updating a compatible model on the
external board does not require rebuilding, but the API loads it only at
startup. With this `--rm` setup, stop and rerun the container to load it again.

### Remaining limitations

Vetiver emits a warning about a possible notebook environment during container
startup. Startup and predictions succeeded; the warning's cause remains
unresolved. The image currently installs the full development requirements,
not a reduced API-only dependency set. This is a working learning image, not a
reviewed production deployment.

Local board defaults and the example mount source are machine-specific. Another
host must supply a trusted, compatible model artifact and configure its path.
The Shiny client still uses a local API URL, and both services require running
processes. Model validation and deployment approval remain separate from report
publication.
