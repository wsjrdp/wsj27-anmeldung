# Compare the migrations of the code with those of the database, without a start of Rails. The containers and
# wsj source this file.

# checkout_migrations <directory with hitobito and the wagons>, the names, sorted by version
checkout_migrations() {
  ls "$1"/hitobito/db/migrate "$1"/hitobito_*/db/migrate | sed -n 's/^\([0-9]\{14\}_.*\)\.rb$/\1/p' | sort
}

# missing_migrations <directory with hitobito and the wagons> <versions in the database>, the names
missing_migrations() {
  checkout_migrations "$1" | applied="$2" awk -F_ '
    BEGIN { split(ENVIRON["applied"], lines, "\n"); for (i in lines) done[lines[i]] }
    !($1 in done)'
}
