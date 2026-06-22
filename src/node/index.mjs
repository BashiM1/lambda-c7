export const handler = async (event) => {
  const name = event.queryStringParameters?.name ?? "Malgus";
  return {
    statusCode: 200,
    body: `Hello from Node — name=${name}`,
  };
};
