# Draft, edit, and publish a ballot

**Goal:** Someone running a book club creates a ballot, fixes it, and publishes it so members can vote.

## Steps

1. Open the home page and follow the link to create a ballot.
   - Expected: A form titled "Create a Ballot" appears with two empty answer rows.
2. Enter the question "What should we read in March?", the description "Pick a book we can finish in four weeks.", the answers "Dune" and "Piranesi", and the URL slug "march-read". Save the ballot.
   - Expected: The ballot admin page shows the question, the description, both answers, and the slug.
   - Expected: The page says the ballot is not yet published.
3. Edit the ballot. Change the description to "Pick a book we can finish in five weeks.", add a third answer "Circe", and move "Circe" to the top of the list. Save the ballot.
   - Expected: The admin page shows the new description.
   - Expected: The admin page lists the answers in this order: Circe, Dune, Piranesi.
4. Publish the ballot.
   - Expected: The page says the ballot is published and shows a link for voters.
   - Expected: The ballot can no longer be edited.
5. Follow the voter link.
   - Expected: A voting page appears with the question "What should we read in March?".
