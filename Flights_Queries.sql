--Q1 Find the busiest airport by the number of flights taking off:

SELECT TOP 1 a.Name, COUNT(*) AS TotalFlights
FROM Flights f
JOIN Airports a
ON f.Origin = a.AirportID
GROUP BY a.Name
ORDER BY TotalFlights DESC

--Q2 Total number of tickets sold per airline:

SELECT a.Name AS Airline, COUNT(*) AS TicketsSold
FROM Tickets t
INNER JOIN Flights f ON t.FlightID = f.FlightID
INNER JOIN Airlines a ON f.AirlineID = a.AirlineID
GROUP BY a.Name

--Q3 List all flights operated by 'IndiGo' with airport names (origin and destination):

SELECT f.FlightID, ap.Name AS OriginAirport, ap1.Name AS DestinationAirport
FROM Flights f
INNER JOIN Airlines a ON f.AirlineID = a.AirlineID
INNER JOIN Airports ap ON f.Origin = ap.AirportID
INNER JOIN Airports ap1 ON f.Destination = ap1.AirportID
WHERE a.Name = 'IndiGo'

--Q4 For each airport, show the top airline by number of departing flights:

WITH CTE_FlightRank AS (
SELECT *, 
	RANK() OVER (PARTITION BY Origin ORDER BY FlightCount DESC) as rk
FROM (
		SELECT f.Origin, f.AirlineID, COUNT (*) AS FlightCount
		FROM Flights f
		GROUP BY f.Origin, f.AirlineID
	) t
)

SELECT a.Name AS Airport, r.FlightCount, al.Name AS Airline
FROM CTE_FlightRank r
JOIN Airports a ON r.Origin = a.AirportID
JOIN Airlines al ON r.AirlineID = al.AirlineID
WHERE rk = 1

--Q5 For each flight, show time taken in hours and categorize it as Short (<2h), Medium (2-5h), or Long (>5h):

SELECT FlightID, DepartureTime, ArrivalTime,
		CAST(DATEDIFF(MINUTE, DepartureTime, ArrivalTime) / 60.0 AS DECIMAL(10,2)) AS DurationHours,
	CASE
		WHEN DATEDIFF(MINUTE, DepartureTime, ArrivalTime) < 120 THEN 'Short'
		WHEN DATEDIFF(MINUTE, DepartureTime, ArrivalTime) BETWEEN 120 AND 300 THEN 'Medium'
		ELSE 'Long'
	END AS FlightLength
FROM Flights

--Q6 Show each passenger's first and last flight dates and number of flights:

WITH CTE_FlightsNo AS (
			SELECT PassengerID,
					MIN(f.DepartureTime) AS FirstFlight,
					MAX(f.DepartureTime) AS LastFlight,
					COUNT(*) AS TotalFlights
			FROM Tickets t
			JOIN Flights f ON t.FlightID = f.FlightID
			GROUP BY PassengerID
)
SELECT p.Name, cte.FirstFlight, cte.LastFlight, cte.TotalFlights
FROM CTE_FlightsNo cte
JOIN Passengers p ON cte.PassengerID = p.PassengerID

--Q7 Find flights with the highest price ticket sold for each route (origin -> desitation):

WITH CTE_RouteTickets AS (
		SELECT f.FlightID, f.Origin, f.Destination, t.TicketID, t.Price,
			RANK() OVER (PARTITION BY f.Origin, f.Destination ORDER BY t.Price DESC) AS rk
		FROM tickets t
		JOIN Flights f ON t.FlightID = f.FlightID
)
SELECT a1.Name AS Origin, a2.Name AS Destination, rt.Price, rt.TicketID
FROM CTE_RouteTickets rt
JOIN Airports a1 ON rt.Origin = a1.AirportID
JOIN Airports a2 ON rt.Destination = a2.AirportID
WHERE rk = 1

--Q8 Find the highest spending passenger in each Frequent Flyer Status group

WITH CTE_Spending AS (
SELECT *,
	RANK() OVER (PARTITION BY FrequentFlyerStatus ORDER BY TotalSpent DESC) AS rk
	FROM (
		SELECT p.PassengerID, p.Name, p.FrequentFlyerStatus, SUM(t.Price) AS TotalSpent
		FROM Passengers p
		JOIN Tickets t
		ON p.PassengerID = t.PassengerID
		GROUP BY p.PassengerID, p.Name, p.FrequentFlyerStatus
	) t
)
SELECT Name, FrequentFlyerStatus, TotalSpent
FROM CTE_Spending
WHERE rk = 1

--Q9 Find the total revenue and number of tickets sold for each airline, and rank the airlines based on total revenue

SELECT a.AirlineID, a.Name AS AirlineName,
		COUNT(t.TicketID) AS TicketsSold,
		SUM(t.Price) AS TotalRevenue
FROM Airlines a
JOIN Flights f ON a.AirlineID = f.AirlineID
JOIN Tickets t ON f.FlightID = t.FlightID
GROUP BY a.AirlineID, a.Name
ORDER BY TotalRevenue DESC

--Q10 For each passenger, identify their most frequently used airline. If a passenger has multiple airlines with
--same highest usage, show all such airlines.

WITH CTE_AirlineRank AS (
SELECT *, RANK() OVER (PARTITION BY PassengerID ORDER BY TicketsWithAirline DESC) AS AirlineRank
FROM (
		SELECT p.PassengerID, p.Name AS PassengerName, a.AirlineID, a.Name AS AirlineName,
			COUNT(*) AS TicketsWithAirline
		FROM Passengers p
		JOIN Tickets t ON p.PassengerID = t.PassengerID
		JOIN Flights f ON t.FlightID = f.FlightID
		JOIN Airlines a ON f.AirlineID = a.AirlineID
		GROUP BY p.PassengerID, p.Name, a.AirlineID, a.Name
	) t
)
SELECT PassengerID, PassengerName, AirlineName, TicketsWithAirline
FROM CTE_AirlineRank
WHERE AirlineRank = 1