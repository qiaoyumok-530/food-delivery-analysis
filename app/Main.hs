-- | Prints the full report.
--   Usage:  cabal run food-delivery -- data/food_orders_new_delhi.csv
module Main (main) where

import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)

import Analysis 
import Variant

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      contents <- readFile path
      putStrLn ("Loaded " ++ show (length (lines contents)) ++ " lines from " ++ path)
      let (orders, skipped) = parseOrders contents

      putStrLn("Loaded" ++ show (length (lines contents)) ++ "lines from " ++ path)
      putStrLn("Successfully parsed orders: " ++ show(length orders))
      putStrLn("Skipped invalid rows: " ++ show skipped)

      putStrLn "\n=== Q1: Restaurant Demand and Orders by Payment Method ==="
      putStrLn "Top 3 restaurants by order count"
      mapM_ print (topRestaurants 3 orders)

      putStrLn "Orders by Payment Method"
      mapM_ print (ordersByPayment orders)

      putStrLn "=== Q2: Discount Analysis ==="
      putStrLn "Total discount by offer type:"
      mapM_ print (discountTotals orders)
      putStrLn "Costliest discount offer:"
      print (costliestOffer orders)
      putStrLn "Average discount per order:"
      print (averageDiscount orders)

      putStrLn "=== Q3: Profitability Analysis ==="
      putStrLn "Total platform profit or loss:"
      print (totalProfit orders)
      putStrLn "Percentage of loss-making orders:"
      print (lossPercentage orders)
      putStrLn "Top 3 restaurants by total profit:"
      mapM_ print (topProfitRestaurants 3 orders)

      putStrLn("Recommendation: ")
      
      -- TODO: parse, then print clearly labelled answers to Q1, Q2 and Q3
    _ -> hPutStrLn stderr "Usage: food-delivery <path-to-csv>"
